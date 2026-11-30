#!/usr/bin/env python3
"""Uploads the story assets in b2_upload/ to the Backblaze B2 bucket.

The folder mirrors the bucket: b2_upload/stories/x/cover.webp is uploaded as
stories/x/cover.webp. Files already in the bucket with the same content are
skipped, so running it again only sends what changed.

    # see what would be uploaded (no key needed)
    python3 tool/upload_to_b2.py --dry-run

    # upload
    B2_KEY_ID=... B2_APPLICATION_KEY=... python3 tool/upload_to_b2.py

The key needs write access to the bucket (Backblaze console -> Application
Keys -> Add a New Application Key -> "Read and Write" on AppAssets1234).
Keep it out of .env: .env ships inside the app.

At the end it prints the B2_DOWNLOAD_BASE_URL line to put in .env.
Standard library only (Python 3.9+).
"""
import argparse
import base64
import hashlib
import json
import os
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

API = 'https://api.backblazeb2.com/b2api/v2'
CONTENT_TYPES = {
    '.webp': 'image/webp',
    '.png': 'image/png',
    '.jpg': 'image/jpeg',
    '.jpeg': 'image/jpeg',
    '.gif': 'image/gif',
    '.mp4': 'video/mp4',
    '.m4v': 'video/mp4',
    '.mov': 'video/quicktime',
    '.webm': 'video/webm',
    '.json': 'application/json',
    '.mp3': 'audio/mpeg',
    '.m4a': 'audio/mp4',
}
SKIP = {'.DS_Store', 'README.md'}


def call(url, headers=None, body=None):
    data = None if body is None else json.dumps(body).encode()
    request = urllib.request.Request(url, data=data, headers=headers or {})
    try:
        with urllib.request.urlopen(request) as response:
            return json.loads(response.read())
    except urllib.error.HTTPError as error:
        detail = error.read().decode(errors='replace')
        sys.exit(f'{url.rsplit("/", 1)[-1]} failed ({error.code}): {detail}')


def sha1(path):
    digest = hashlib.sha1()
    with open(path, 'rb') as file:
        for chunk in iter(lambda: file.read(1 << 20), b''):
            digest.update(chunk)
    return digest.hexdigest()


def local_files(root):
    for path in sorted(root.rglob('*')):
        if path.is_file() and path.name not in SKIP:
            yield path.relative_to(root).as_posix(), path


def existing_files(account, bucket_id, prefix):
    """Bucket path -> sha1 of what is already uploaded under prefix."""
    found, start = {}, None
    while True:
        body = {'bucketId': bucket_id, 'prefix': prefix, 'maxFileCount': 1000}
        if start:
            body['startFileName'] = start
        page = call(f'{account["apiUrl"]}/b2api/v2/b2_list_file_names',
                    {'Authorization': account['authorizationToken']}, body)
        for item in page['files']:
            found[item['fileName']] = item.get('contentSha1')
        start = page.get('nextFileName')
        if not start:
            return found


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('folder', nargs='?', default='b2_upload', help='folder that mirrors the bucket')
    parser.add_argument('--bucket', default=os.environ.get('B2_BUCKET_NAME', 'AppAssets1234'))
    parser.add_argument('--dry-run', action='store_true', help='list the uploads without sending anything')
    args = parser.parse_args()

    root = Path(args.folder)
    files = list(local_files(root))
    if not files:
        sys.exit(f'Nothing to upload in {root}/')

    if args.dry_run:
        for name, path in files:
            kind = CONTENT_TYPES.get(path.suffix.lower(), 'b2/x-auto')
            print(f'  {name}  ({path.stat().st_size // 1024} KB, {kind})')
        print(f'{len(files)} files would go to bucket {args.bucket}.')
        return

    key_id = os.environ.get('B2_KEY_ID')
    key = os.environ.get('B2_APPLICATION_KEY')
    if not key_id or not key:
        sys.exit('Set B2_KEY_ID and B2_APPLICATION_KEY (see the top of this file).')

    token = base64.b64encode(f'{key_id}:{key}'.encode()).decode()
    account = call(f'{API}/b2_authorize_account', {'Authorization': f'Basic {token}'})
    auth = {'Authorization': account['authorizationToken']}

    allowed = account.get('allowed') or {}
    bucket_id = allowed.get('bucketId') if allowed.get('bucketName') == args.bucket else None
    if not bucket_id:
        buckets = call(f'{account["apiUrl"]}/b2api/v2/b2_list_buckets', auth,
                       {'accountId': account['accountId'], 'bucketName': args.bucket})['buckets']
        if not buckets:
            sys.exit(f'Bucket {args.bucket} not found for this key.')
        bucket_id = buckets[0]['bucketId']

    prefixes = {name.split('/', 1)[0] + '/' if '/' in name else name for name, _ in files}
    already = {}
    for prefix in prefixes:
        already.update(existing_files(account, bucket_id, prefix))

    upload = None
    sent = skipped = 0
    for name, path in files:
        digest = sha1(path)
        if already.get(name) == digest:
            skipped += 1
            print(f'  same      {name}')
            continue

        for attempt in range(3):
            if upload is None:
                upload = call(f'{account["apiUrl"]}/b2api/v2/b2_get_upload_url', auth, {'bucketId': bucket_id})
            data = path.read_bytes()
            request = urllib.request.Request(upload['uploadUrl'], data=data, headers={
                'Authorization': upload['authorizationToken'],
                'X-Bz-File-Name': urllib.parse.quote(name, safe='/'),
                'Content-Type': CONTENT_TYPES.get(path.suffix.lower(), 'b2/x-auto'),
                'Content-Length': str(len(data)),
                'X-Bz-Content-Sha1': digest,
            })
            try:
                with urllib.request.urlopen(request) as response:
                    response.read()
                break
            except urllib.error.HTTPError as error:
                # B2 asks for a fresh upload URL after these.
                if error.code in (401, 408, 500, 503) and attempt < 2:
                    upload = None
                    continue
                sys.exit(f'Upload of {name} failed ({error.code}): {error.read().decode(errors="replace")}')
        sent += 1
        print(f'  uploaded  {name}')

    print(f'\nDone: {sent} uploaded, {skipped} already there.')
    print('\nFor a public bucket, put this line in .env:')
    print(f'B2_DOWNLOAD_BASE_URL={account["downloadUrl"]}/file/{args.bucket}')


if __name__ == '__main__':
    main()
