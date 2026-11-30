-- "The River Remembers": the sample story in the chapter-document layout.
--
-- Run after supabase/migrations/20261116000000_story_chapter_documents.sql.
-- Re-running replaces the story with this file's version (and bumps each
-- chapter's version, so phones refresh their cached copy).
--
-- Generated from assets/stories/the_river_remembers/ch*.json.

begin;

insert into public.stories (id, title, tagline, description, genre, cover_path, sort_order, published)
values ('the_river_remembers', 'The River Remembers', 'A dream of a river, a chest and a promise.', 'One night a dream carries the reader into the story of the mother of Musa, peace be upon him, told only as the Quran tells it: the decree, the chest on the water, the sister who follows unseen, and a promise that is kept.', 'Spiritual', 'stories/the_river_remembers/cover.webp', 0, true)
on conflict (id) do update set
  title = excluded.title, tagline = excluded.tagline,
  description = excluded.description, genre = excluded.genre,
  cover_path = excluded.cover_path, published = excluded.published;

-- Chapter 1: The Basket
insert into public.story_chapters (story_id, number, title, script)
values ('the_river_remembers', 1, 'The Basket', $chapter$
{
  "format": "story-chapter/2",
  "meta": {
    "story_id": "the_river_remembers",
    "chapter": 1,
    "title": "The Basket",
    "start_scene": "s01_dream_house",
    "language": "en",
    "version": 1,
    "ambience": "dust",
    "content_notes": [
      "Prophets are NEVER shown or voiced. Prophet Musa (peace be upon him) appears only as a back, a shadow, or through what he does. The infant is never shown; the dream looks away.",
      "Dream scenes follow the Quranic account (28:4-13, 20:37-40, and later 28:22-24). Every added detail in the dream is atmosphere only (light, sound, the movement of hands, the mood of a room) and never states, changes or contradicts anything the Quran says.",
      "Deliberately left out because they are not in the Quran: a dream of Pharaoh and its interpretation by priests; names such as the queen's name; the river being named; who named the infant; the queen's inability to bear children; Pharaoh's personal reaction to the infant; the mother nursing him inside the palace; any invented speech for a Prophet. Where the Quran gives no location or detail (for example where the reunion happens), the dream does not show one.",
      "Names not given in the Quran (the mother, the sister, the queen) are not given here either."
    ]
  },
  "variables": {},
  "characters": {
    "mother": {
      "name": "The Mother",
      "role": "Dream. Unnamed, as in the Quran.",
      "expressions": [
        "afraid",
        "steady",
        "grieving",
        "relieved"
      ],
      "sprite": null
    },
    "sister": {
      "name": "The Girl on the Bank",
      "role": "Dream. Unnamed.",
      "expressions": [
        "neutral",
        "alert",
        "innocent"
      ],
      "sprite": null
    },
    "queen": {
      "name": "The Lady of the Palace",
      "role": "Dream. Unnamed (the wife of Pharaoh).",
      "expressions": [
        "neutral",
        "tender"
      ],
      "sprite": null
    },
    "servant": {
      "name": "Servant",
      "role": "Dream.",
      "expressions": [
        "afraid"
      ],
      "sprite": null
    }
  },
  "assets": {
    "base": "stories/the_river_remembers"
  },
  "scenes": {
    "s01_dream_house": {
      "background": "dream_pharaoh_hall",
      "music": "dream_theme_low_strings",
      "steps": [
        {
          "type": "narration",
          "text": "Sleep arrives like a hand lowering a lamp. One moment Aylin is staring at the ceiling of her Istanbul flat, rain ticking on the glass. The next, the ceiling is gone."
        },
        {
          "type": "narration",
          "text": "In its place: a hall so tall the roof is lost in shadow. Stone pillars, thick as old trees. A heat that has been standing in this room for centuries. Attendants line the walls, and none of them see her."
        },
        {
          "type": "thought",
          "tone": "skeptic",
          "text": "I'm dreaming. I know I'm dreaming. So why is my heart going like this?"
        },
        {
          "type": "narration",
          "text": "At the far end of the hall, on a raised seat, sits a man for whom the entire room has been arranged. He never raises his voice. Everyone else lowers theirs. The dream does not need to give his name; the word is a title, and the room knows what it means: Pharaoh."
        },
        {
          "type": "narration",
          "text": "At his side, close as a shadow, stands one more figure. The Book keeps the same company in the same sentence: Pharaoh, and Haman, and their armies.",
          "source": "Quran 28:6"
        },
        {
          "type": "narration",
          "text": "He has raised himself high in the land. He has split its people into camps, favouring some and crushing others. One group he keeps weak: their sons he kills, their daughters he leaves alive. Aylin hears it the way an archivist hears a charge sheet read out, flat and quiet, because the facts are heavy enough already.",
          "source": "Quran 28:4"
        },
        {
          "type": "thought",
          "tone": "skeptic",
          "text": "Nene's first rule of archives: label every line with its source. Some retellings give this king a dream, and priests to explain it. The Book doesn't. It says only what he did. So that's all I'll watch."
        },
        {
          "type": "narration",
          "text": "The decree is never shouted. It is passed from mouth to mouth, down the steps and out through the gates. A scribe lowers his eyes. A guard shifts his weight. Somewhere beyond the walls, a city learns that it is being counted."
        },
        {
          "type": "thought",
          "text": "The most frightening kind of power is the kind that is calm about it."
        },
        {
          "type": "narration",
          "text": "Then a second sentence reaches her, a quiet one that does not belong to the hall at all: We wished to show favour to those who were weakened in the land, to make them leaders and inheritors, to establish them in the land, and to show Pharaoh and Haman and their armies, through them, what they had feared.",
          "source": "Quran 28:5-6"
        },
        {
          "type": "thought",
          "tone": "faith",
          "text": "The ones being crushed are the ones being promised. The ones doing the crushing are the ones being warned. In the same breath, in the same hall."
        },
        {
          "type": "goto",
          "scene": "s01b_dream_street"
        }
      ],
      "ambience": "dust"
    },
    "s01b_dream_street": {
      "background": "dream_street_night",
      "music": "dream_theme_low_strings",
      "steps": [
        {
          "type": "narration",
          "text": "The hall folds away like a page being turned, and Aylin is standing in a narrow street at night. Low doors. Shuttered windows. A quarter where people have learned to lower their voices without noticing."
        },
        {
          "type": "narration",
          "text": "Boots. A fist on a neighbour's door. A pause longer than any sound. Then a woman's voice, and Aylin turns her face away; the dream turns with her. There are things she is not asked to watch."
        },
        {
          "type": "thought",
          "text": "I won't describe it. I don't have the right. I'll say only this: it was done to real mothers, and it was done by counting."
        },
        {
          "type": "narration",
          "text": "The boots move on, door by door. Behind one low door, a lamp is still burning."
        },
        {
          "type": "goto",
          "scene": "s01c_dream_mother"
        }
      ],
      "ambience": "dream"
    },
    "s01c_dream_mother": {
      "background": "dream_house_night",
      "music": "dream_theme_low_strings",
      "steps": [
        {
          "type": "narration",
          "text": "Clay walls. One oil lamp. The smell of wet reeds drifting in from the river that runs close behind the houses."
        },
        {
          "type": "narration",
          "text": "A woman kneels beside a small shape wrapped in a blanket. The dream bends Aylin's gaze to the lamp flame before she can see more. Out of courtesy, it never lets her look at the child's face."
        },
        {
          "type": "narration",
          "text": "The woman is not singing. She is moving her lips around a lullaby without letting any sound out, the way you do when the walls are thin and the world is listening. Outside, the boots pass her door and do not stop. She does not move until the sound is gone."
        },
        {
          "type": "thought",
          "text": "Nene told me this story a hundred times. Never once did she say how quiet the mother would be. Fear that big doesn't scream. It holds its breath."
        },
        {
          "type": "dialogue",
          "speaker": "mother",
          "expression": "afraid",
          "text": "Hush, little one. Not a sound. Only breathe."
        },
        {
          "type": "thought",
          "text": "Musa, peace be upon him. I know the name. The dream, politely, doesn't use it."
        },
        {
          "type": "narration",
          "text": "Then something happens that Aylin has no word for. No thunder. No light she could point to. The mother simply goes still, like a person listening to a sentence being spoken inside her. The Book says it is Allah (سُبْحَٰنَهُۥ وَتَعَٰلَىٰ) who inspires her: nurse him, and when you fear for him, set him upon the river. Do not fear and do not grieve. He will be returned to you, and he will be made one of the messengers.",
          "source": "Quran 28:7"
        },
        {
          "type": "narration",
          "text": "Her shoulders drop half an inch. It is the smallest movement in the world, and it changes everything in the room."
        },
        {
          "type": "thought",
          "tone": "faith",
          "text": "She isn't calm. She is choosing. Those are not the same thing, and I never knew it."
        },
        {
          "type": "narration",
          "text": "So she nurses him. Days turn over like pages. The street outside is counted, door by door, and the lullaby stays inside the walls. Then comes a night when her fear for him is simply bigger than the room. She knows what the sentence told her to do when that night came."
        },
        {
          "type": "goto",
          "scene": "s01d_dream_chest"
        }
      ],
      "ambience": "embers"
    },
    "s01d_dream_chest": {
      "background": "dream_house_night",
      "music": "dream_theme_grief",
      "steps": [
        {
          "type": "narration",
          "text": "By the lamp she prepares a small chest. Aylin watches the hands, because the dream has arranged it so that she can only watch the hands: how they smooth the lining, test the seam, try the lid, and then test the seam again. They are the hands of someone who is not ready, doing a thing that is ready."
        },
        {
          "type": "thought",
          "tone": "skeptic",
          "text": "Tabut. A chest. The Arabic word is closer to 'box' than to 'basket'. Nene always said basket, and the whole world says basket, so I'll say it too. But a chest is something you close."
        },
        {
          "type": "narration",
          "text": "She nurses him once more, slowly, as if a moment could be made to stretch if she only stayed very still."
        },
        {
          "type": "narration",
          "text": "Against the far wall sits a small girl who has stopped pretending to be bored. Nobody has told her anything yet. She understands everything."
        },
        {
          "type": "narration",
          "text": "The Book keeps the rest of the instruction, the part nobody likes to repeat: cast him into the chest, cast the chest into the river, and the river will throw it onto the bank; there, one who is an enemy to Me and an enemy to him will take him.",
          "source": "Quran 20:39"
        },
        {
          "type": "thought",
          "tone": "faith",
          "text": "An enemy will take him. And she is still told not to fear. That sentence shouldn't be bearable. She bears it."
        },
        {
          "type": "narration",
          "text": "Then, from the same verse, a line that is not meant for the mother at all, but for the child, across the whole length of his life: I cast upon you love from Me, so that you would be raised under My eye. Aylin hears it the way you hear someone else's name called in a crowded room.",
          "source": "Quran 20:39"
        },
        {
          "type": "thought",
          "text": "Before any palace had seen him, love had already been set upon him."
        },
        {
          "type": "narration",
          "text": "The lid is lowered, gently, by someone who hopes to be stopped. Nobody stops her."
        },
        {
          "type": "goto",
          "scene": "s02_dream_river"
        }
      ],
      "ambience": "embers"
    },
    "s02_dream_river": {
      "background": "dream_river_dawn",
      "music": "dream_theme_water",
      "steps": [
        {
          "type": "narration",
          "text": "Dawn. Mist lies on the river like breath on glass. The mother walks to the bank with the basket pressed against her chest. A small girl follows a step behind, trying very hard to look bored."
        },
        {
          "type": "dialogue",
          "speaker": "sister",
          "expression": "alert",
          "text": "Mother, there are people on the far bank."
        },
        {
          "type": "dialogue",
          "speaker": "mother",
          "expression": "steady",
          "text": "Then we are only two women who came for water."
        },
        {
          "type": "narration",
          "text": "She kneels. For a long moment her hands will not open. Aylin counts: one, two, three. If she cannot stop it, she can at least count it."
        },
        {
          "type": "thought",
          "text": "Ten more seconds. Give her ten more. I would have held on for ten more."
        },
        {
          "type": "narration",
          "text": "The hands open. The basket does not sink. It turns once, politely, as though the river had been expecting it, and goes."
        },
        {
          "type": "thought",
          "text": "That's the part that breaks me. It floats so willingly."
        },
        {
          "type": "narration",
          "text": "The river does what the verse said it would do. No wave, no wonder that anyone on the far bank would notice: only a chest and a current keeping an appointment, bending toward a bank that Aylin cannot see yet.",
          "source": "Quran 20:39"
        },
        {
          "type": "dialogue",
          "speaker": "mother",
          "expression": "steady",
          "text": "Follow him. Along the bank. Don't run. Don't stare at him. Don't let anyone see that you are looking."
        },
        {
          "type": "narration",
          "text": "The girl nods. She picks a handful of reeds. She hums. She walks the bank like someone with nowhere in the world to be. She watches him from a distance, and the people on the bank do not perceive that she is watching at all.",
          "source": "Quran 28:11"
        },
        {
          "type": "thought",
          "text": "Follow, and be unnoticed. Everyone remembers the mother. Nobody in my head ever stood next to the girl. She has the hardest job of all: to watch, and to do nothing, until the exact moment she is needed."
        },
        {
          "type": "goto",
          "scene": "s03_dream_home"
        }
      ],
      "ambience": "dream"
    },
    "s03_dream_home": {
      "background": "dream_house_empty_dawn",
      "music": "dream_theme_grief",
      "steps": [
        {
          "type": "narration",
          "text": "Home. The room is exactly as it was an hour ago, which is the cruelty of it. A small dent in the blanket. The smell of milk. A lamp somebody forgot to blow out."
        },
        {
          "type": "narration",
          "text": "The mother sits. She picks up the cloth that covered the basket and holds it as if it were still warm."
        },
        {
          "type": "narration",
          "text": "Her heart empties the way a well empties, with a sound only she can hear. For one breath she is about to run into the street and tell the entire city. Then something steadies her heart, firmly, like a palm held over a flame, and the cry stays inside the walls.",
          "source": "Quran 28:10"
        },
        {
          "type": "dialogue",
          "speaker": "mother",
          "expression": "grieving",
          "text": "..."
        },
        {
          "type": "narration",
          "text": "She weeps into the cloth without a sound, mouthing the lullaby. She stops in the middle of a line, as if the next word were too heavy."
        },
        {
          "type": "thought",
          "text": "I have said 'I understand' at a dozen funerals. I didn't. I am so sorry, to every one of them."
        },
        {
          "type": "thought",
          "tone": "faith",
          "text": "Faith here isn't a warm feeling. It's a woman crying with her whole body and still leaving the door unlatched for hope."
        },
        {
          "type": "narration",
          "text": "Far downriver, a small girl keeps walking, humming to herself, with her eyes on nothing at all."
        },
        {
          "type": "goto",
          "scene": "s04_dream_found"
        }
      ],
      "ambience": "dust"
    },
    "s04_dream_found": {
      "background": "dream_palace_riverbank",
      "music": "dream_theme_palace",
      "steps": [
        {
          "type": "narration",
          "text": "Elsewhere, downriver, where the water slows beside gardens that belong to the king."
        },
        {
          "type": "narration",
          "text": "The river does what it was told. It throws the chest up onto the bank at the edge of the royal gardens, and the people of Pharaoh's household take it up. Their faces drain of colour: they know the decree. One of them draws back the cloth, and the dream, gently, turns Aylin's gaze toward the water. She never sees the child's face. It feels like courtesy.",
          "source": "Quran 28:8"
        },
        {
          "type": "thought",
          "text": "All right. I won't look. Some things are not mine to see."
        },
        {
          "type": "dialogue",
          "speaker": "servant",
          "expression": "afraid",
          "text": "My lady, it is one of them. The king's order... we should..."
        },
        {
          "type": "narration",
          "text": "A woman's voice cuts through the fear, steady and unhurried: the wife of Pharaoh. The Book gives her no name, and neither will the dream."
        },
        {
          "type": "dialogue",
          "speaker": "queen",
          "expression": "tender",
          "text": "A comfort of the eye for me and for you. Do not kill him. Perhaps he will be of use to us. Or we may take him as a son.",
          "source": "Quran 28:9"
        },
        {
          "type": "narration",
          "text": "The Book adds a sentence that sits uncomfortably beside all that tenderness: they took him up, and the end of it would be that he became to them an enemy and a cause of grief. Pharaoh and Haman and their armies were people of error.",
          "source": "Quran 28:8"
        },
        {
          "type": "narration",
          "text": "They do not realise it, but the very people who were hunting him have just carried him into the safest room in the most dangerous house in the land.",
          "source": "Quran 28:8-9"
        },
        {
          "type": "thought",
          "tone": "skeptic",
          "text": "Coincidence has a limit, and this is past it. Or else my sleeping brain is simply a very good storyteller. I can't tell which from inside a dream. Maybe honesty is admitting that."
        },
        {
          "type": "narration",
          "text": "Beyond the garden wall, half hidden behind a fig tree, a girl is looking at a bird. Aylin is the only one who sees how white her knuckles are."
        },
        {
          "type": "goto",
          "scene": "s04b_dream_nurses"
        }
      ],
      "ambience": "dream"
    },
    "s04b_dream_nurses": {
      "background": "dream_palace_riverbank",
      "music": "dream_theme_hope",
      "steps": [
        {
          "type": "narration",
          "text": "Word moves through the palace faster than water. Nurses are sent for, one after another, and each is tried. The child refuses every one. The Book says it plainly: We had forbidden him from nurses beforehand.",
          "source": "Quran 28:12"
        },
        {
          "type": "thought",
          "text": "Of course he does. Someone is keeping an appointment."
        },
        {
          "type": "narration",
          "text": "In the lady's face, tenderness is beginning to turn into worry. A hall full of experienced women, and the one thing none of them can do is the one thing he needs."
        },
        {
          "type": "narration",
          "text": "The girl steps out from behind the fig tree, light as a stranger with a helpful idea. No one in that hall knows who she is. The Book says it clearly: they did not perceive.",
          "source": "Quran 28:11"
        },
        {
          "type": "dialogue",
          "speaker": "sister",
          "expression": "innocent",
          "text": "Shall I direct you to a household that will take responsibility for him on your behalf, and who will be sincere to him?"
        },
        {
          "type": "narration",
          "text": "A hundred eyes turn. A hundred ways this could go wrong. And then the lady, tired of crying and tender all at once, says simply: take us there."
        },
        {
          "type": "goto",
          "scene": "s05_dream_return"
        }
      ],
      "ambience": "dust"
    },
    "s05_dream_return": {
      "background": "dream_house_empty_dawn",
      "music": "dream_theme_hope",
      "steps": [
        {
          "type": "narration",
          "text": "Back in the clay room, the mother has been told to be patient, a little longer, a little longer. The door opens. The girl is out of breath and trying to say the whole day in one sentence."
        },
        {
          "type": "narration",
          "text": "The dream cuts the journey, the way dreams do. Aylin never learns where the reunion happens. The Book does not say, so the dream doesn't either. She is shown only what matters: a doorway, a pair of arms, and the mother's face."
        },
        {
          "type": "narration",
          "text": "The mother's face does something Aylin will never be able to describe to anyone: a whole body remembering how to breathe. So that her eyes would be comforted, so that she would not grieve, and so that she would know the promise of Allah is true. The Book adds, quietly: but most of them do not know.",
          "source": "Quran 28:13"
        },
        {
          "type": "thought",
          "tone": "faith",
          "text": "She knew. She was told, and she still had to walk to the riverbank. Knowing doesn't mean getting to skip the river."
        },
        {
          "type": "thought",
          "text": "'Most of them do not know.' Most people spend their whole lives at the riverbank and never see the end of the sentence. I've been most people for a long time."
        },
        {
          "type": "narration",
          "text": "The dream folds the years like a sheet and shows her nothing of them. The Book says elsewhere, in the king's own mouth, that the child grew up in that house and stayed among them for years of his life.",
          "source": "Quran 26:18"
        },
        {
          "type": "narration",
          "text": "The room begins to ripple. The sound of the river turns into the sound of rain on a window."
        },
        {
          "type": "end",
          "ending_id": "ch1_complete",
          "title": "The Basket"
        }
      ],
      "ambience": "dream"
    }
  }
}
$chapter$::jsonb)
on conflict (story_id, number) do update set
  title = excluded.title, script = excluded.script;

-- Chapter 2: The Well
insert into public.story_chapters (story_id, number, title, script)
values ('the_river_remembers', 2, 'The Well', $chapter$
{
  "format": "story-chapter/2",
  "meta": {
    "story_id": "the_river_remembers",
    "chapter": 2,
    "title": "The Well",
    "start_scene": "s11_dream_well",
    "language": "en",
    "version": 1,
    "ambience": "dust",
    "content_notes": [
      "Prophets are NEVER shown or voiced. Prophet Musa (peace be upon him) appears only as a back, a shadow, or through what he does. The infant is never shown; the dream looks away.",
      "Dream scenes follow the Quranic account (28:4-13, 20:37-40, and later 28:22-24). Every added detail in the dream is atmosphere only (light, sound, the movement of hands, the mood of a room) and never states, changes or contradicts anything the Quran says.",
      "Deliberately left out because they are not in the Quran: a dream of Pharaoh and its interpretation by priests; names such as the queen's name; the river being named; who named the infant; the queen's inability to bear children; Pharaoh's personal reaction to the infant; the mother nursing him inside the palace; any invented speech for a Prophet. Where the Quran gives no location or detail (for example where the reunion happens), the dream does not show one.",
      "Names not given in the Quran (the mother, the sister, the queen) are not given here either."
    ]
  },
  "variables": {},
  "characters": {
    "stranger": {
      "name": "The Stranger at the Well",
      "role": "Dream. NEVER shown from the front; silhouette/back only.",
      "expressions": [
        "silhouette"
      ],
      "show": false
    }
  },
  "assets": {
    "base": "stories/the_river_remembers"
  },
  "scenes": {
    "s11_dream_well": {
      "background": "dream_well_noon",
      "music": "dream_theme_desert",
      "steps": [
        {
          "type": "narration",
          "text": "Sun. Dust. A well in a land where nothing is easy. Shepherds crowd the water; their flocks push and shove."
        },
        {
          "type": "narration",
          "text": "Apart from them stand two women, holding their sheep back, eyes lowered. Nobody notices them. Aylin does, the way she noticed the sister."
        },
        {
          "type": "narration",
          "text": "A stranger arrives, travel-worn, exiled from a home he cannot return to. The dream keeps him as a figure from behind: a back, a staff, a long shadow. Aylin finds she doesn't mind.",
          "source": "Quran 28:22-23"
        },
        {
          "type": "thought",
          "text": "I wasn't asked to see his face. I was asked to see what he did."
        },
        {
          "type": "narration",
          "text": "He does not water his own animals first. He walks over to the two women and asks a short question."
        },
        {
          "type": "dialogue",
          "speaker": "stranger",
          "expression": "silhouette",
          "text": "What is your matter?"
        },
        {
          "type": "narration",
          "text": "They tell him: they cannot water until the shepherds leave, and their father is a very old man."
        },
        {
          "type": "narration",
          "text": "Without a speech, he waters their flock for them. Then he withdraws into the shade and says, to no one in the world but the One who hears him: My Lord, I am in need of whatever good You send down to me.",
          "source": "Quran 28:24"
        },
        {
          "type": "thought",
          "tone": "faith",
          "text": "He asked first. Before judging, before fixing, he asked what was wrong. And then he admitted he was empty-handed."
        },
        {
          "type": "thought",
          "text": "Strong enough to carry water. Humble enough to say 'I need'. I've only ever been good at one of those."
        },
        {
          "type": "narration",
          "text": "The rope creaks. The creak becomes the sound of the library door."
        },
        {
          "type": "end",
          "ending_id": "ch2_complete",
          "title": "The Well"
        }
      ],
      "ambience": "dust"
    }
  }
}
$chapter$::jsonb)
on conflict (story_id, number) do update set
  title = excluded.title, script = excluded.script;

commit;
