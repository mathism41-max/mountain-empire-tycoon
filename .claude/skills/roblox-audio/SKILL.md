---
name: roblox-audio
description: "Son Roblox (API audio AudioPlayer / AudioEmitter / AudioListener / Wire, Sound et SoundGroup existants, envois et permissions, son spatial, mixage, volumes, niveaux) pour Mountain Empire Tycoon. À utiliser pour ajouter, corriger ou relire un son, une musique, une ambiance ou le réglage des volumes, ou quand un son est muet pour les autres, trop fort, sature, part en retard ou bouge avec la caméra."
---

> **Adaptations Mountain Empire** — fusion de deux sources :
> 1. `roblox-audio` du dépôt TabooHarmony/roblox-brain (licence MIT, `LICENSE-roblox-brain-MIT.txt`, texte amont daté 2026-11-29) : copié ci-dessous, parties « Traps », « Limits », §1, §2.
> 2. `audio-design` du dépôt gamedev-skills/awesome-gamedev-agent-skills (licence Apache 2.0, `LICENSE-awesome-gamedev-agent-skills-Apache-2.0.txt` et `NOTICE-awesome-gamedev-agent-skills.txt`) : **réécrit et modifié** pour Roblox dans la section « Mixage du projet » (les exemples Godot, Unity et FMOD ont été retirés ; les principes de bus, de niveaux, de canard et de variation ont été transposés). Fichier modifié par le Studio Director le 2026-12-09.
>
> Ce qui change par rapport aux originaux, et pourquoi :
> - **État du projet** : les sons existants utilisent l'ancien système (`Sound` + `SoundGroup` « Effects » / « Interface » dans `src/client/UI/Feedback.luau`). Les bonnes pratiques Roblox (outil `get_best_practices` du MCP Studio) placent l'API audio (`AudioPlayer`, `AudioEmitter`, `AudioListener`, `Wire`) en remplacement de `Sound`, `SoundGroup` et `SoundEffect` : **le nouveau son se fait sur l'API audio** ; l'existant migre au fil des modifications, par le Lead, sans réécriture massive.
> - **Réglages de Studio** (`SoundService.DefaultListenerLocation`, simulation acoustique) : ce sont des modifications de la place : accord du créateur avant de les faire par MCP.
> - **Envois audio** : action manuelle du créateur (CLAUDE.md, « upload audio ») ; jamais de son copié d'un autre jeu ni de son « célèbre » repris de la boutique sans licence claire (règle « aucun contenu copié ») ; noter la source et la licence de chaque son dans un fichier de crédits.
> - **Budget** : 24 sons simultanés au plus (`roblox-performance-review`) ; les « sons satisfaisants » du 2e test PS5 restent la référence de ton.
> - **Paramètres** : les curseurs Musique / Effets / Ambiance / Interface sont dans l'écran Paramètres (agent ui-ux, D10).
> - **Renvois** : `roblox-text` (importée, voix de synthèse traduite) ; skills de génération de sons : non importées.
> - Toute API citée ici et jamais utilisée dans `src/` (`AudioFader`, `AudioCompressor`, entrée de canard, `AudioInteractionGroup`) est **à vérifier dans la documentation Roblox** (page de la classe) avant le premier usage.
>
> Les règles du projet (`docs/Decisions.md`, `.claude/rules/`) priment sur ce texte en cas de contradiction.

Sources amont : Roblox Creator Docs (audio objects, audio assets, asset privacy, SoundService, ListenerLocation, AudioPlayer, AudioEmitter, AudioTextToSpeech, AudioStreamReader, Sound), DevForum (simulation acoustique) ; pour la section mixage : Sony ASWG-R001 (cibles de niveau), ITU-R BS.1770.

## Mixage du projet (d'après `audio-design`, Apache 2.0, modifié)

- **Bus** : chaque son sort dans une catégorie, jamais directement : Musique (avec un étage « canard » séparé), Effets, Ambiance, Interface, Voix. Ancien système : un `SoundGroup` par catégorie (déjà le cas pour Effets et Interface). API audio : un objet de volume par catégorie entre les `AudioPlayer` et la sortie (`AudioFader`, à vérifier). Personne ne règle le volume d'un son à la main pour corriger le mix.
- **Curseurs** : le curseur 0..1 des Paramètres est mis au carré avant d'être appliqué au volume de la catégorie (sinon tout le changement audible se fait dans le bas de la course) ; 0 = silence vrai.
- **Marge et niveau** : crête vraie ≤ −1 dBTP ; niveau intégré visé ≈ −24 LUFS (± 2) pour la console et le PC sur télé ou enceintes, ≈ −18 LUFS (± 2) sur téléphone. Les cibles de musique en streaming (−14 LUFS) ne sont pas des cibles de jeu. La section « Limits » ci-dessous donne en plus les niveaux mesurés par l'auteur amont (musique, ambiance, effets).
- **Canard** : la musique baisse sous une voix ou un grand moment (cinématique, palier) en agissant sur l'étage « canard », jamais sur le curseur Musique du joueur (sinon son réglage est perdu). Baisse ≈ −12 dB, retour en 0,3 à 0,5 s pour éviter l'effet de pompe.
- **Variation** : un son répété (pas, pièces « +5,00 € », clics) tire une prise dans une petite réserve, sans répéter la précédente, avec un léger écart de hauteur (± 1 demi-ton, `PlaybackSpeed`) et de volume (± 2 dB).
- **Musique adaptative** : couches ajoutées selon l'intensité, changements de morceau calés sur une fin de mesure, petites ponctuations pour les événements (achat d'un palier, étoile du Guide des Neiges).
- **Mesurer, puis écouter** : enregistrer 2 à 5 minutes de jeu, mesurer le niveau intégré et la crête (outil de mesure EBU R128), puis demander au créateur d'écouter au casque et sur la télé de la PS5.
- **Pièges** : un son hors de toute catégorie échappe aux curseurs ; des pistes lancées séparément dérivent sur une longue boucle ; des sons sans limite de polyphonie s'empilent (utiliser une réserve).

# Roblox Audio

## Scope

Audio playback, mixing, levels and debugging with the audio API (`AudioPlayer`, `AudioEmitter`, `AudioListener`, `Wire`, `Audio*` effects) or legacy `Sound`/`SoundGroup`. Generating or picking sounds: tool skills; translated speech text: `roblox-text`.

"Field case" = seen in one of the owner's projects; verify on your content.

## Traps and review checklist (symptom -> cause -> fix)

- **Plays for you in Studio, silent for others or in another game** -> uploaded audio starts private: only the uploader can use it until the asset privacy system grants it to specific friends or experiences. Grant the experience on the asset's permissions page (or upload as the group that owns the game). The Creator Dashboard "Asset Privacy" toggle covers images, decals and meshes only; it neither causes nor fixes audio access (§1).
- **3D `AudioEmitter` silent, 2D `AudioPlayer -> AudioDeviceOutput` fine** -> no listener. `SoundService.DefaultListenerLocation = Default` creates one only for the default voice setup with the audio API (`VoiceChatService.EnableDefaultVoice`, `UseAudioApi`). Set it to `Camera` or `Character` (the engine then also creates the `AudioDeviceOutput`), or create and wire your own `AudioListener` with `None`. Game scripts can't set it: `PluginOrOpenCloud` capability, so set it in Studio. Also check emitter and listener share an `AudioInteractionGroup` (default listener: empty).
- **`AudioPlayer` "plays" (`IsPlaying` true) but nothing is heard** -> nothing is wired. Every hop needs a `Wire` with `SourceInstance`/`TargetInstance` (`AudioPlayer -> Wire -> AudioDeviceOutput` or `-> AudioEmitter`); audio-API effects are wired in between (one effect can take several players), not parented like legacy `SoundEffect`s.
- **Toolbox sound has none of the audio-API features** -> clicking a Creator Store audio inserts a legacy `Sound`. Copy the asset ID into an `AudioPlayer` instead. `Sound`, `SoundGroup` and `SoundEffect` are "now discouraged" in the docs <!-- temporal: 2026-11 -->; keep working legacy code, build new audio on the audio API.
- **UI click, reward chime or own gunshot pans and jumps as the camera turns** -> a positionless cue played on a 3D voice parked at the camera (field case, reported by players as glitchy audio). Play it flat: `Sound` parented to `SoundService` (no part or attachment) or `AudioPlayer -> AudioDeviceOutput`. The local player's own first-person weapon on an offset part plays in one ear: play it flat, keep 3D for other players' weapons.
- **Shot or blast distorts** -> `Volume` accepts 0-10 (`Sound` default 0.5) but shots at 2.2 clipped (field case). Keep `Volume` <= 1; if a distant sound is too quiet, raise `RollOffMinDistance` per cue (blasts far larger than footsteps) before `Volume`.
- **"Too quiet" thump stays weak when turned up** -> the file has almost no energy above ~300 Hz, or its tail is too short. Layer a bright transient or pick a longer-tailed take; measure band energy and tail, don't just add gain (field case).
- **Hit sound plays late or booms after the slam** -> slice started at 0 while the loudest hit is 0.45 s in (field case). Start the region a few hundredths of a second before the peak, schedule by measured onset, and trim leading silence (many library files open with silence or hold several takes back to back).
- **Middle hit of a fast combo is silent** -> a 0.3 s cooldown dropped a slam 0.28 s after the previous one; a particle throttle gated landing hits (field cases). Set caps from the fastest real event spacing; every visible event gets a sound, even a quiet one.
- **Gunshot sounds clipped, held drill clicks** -> region cut mid-ring (fade only once the tail is ~30 dB down) / held sound built from repeated slices. Play a held sound as one looped voice over a flat-RMS loop region, fast fade in, slow fade out.
- **Test counts too few plays** -> `Sound.Played` did not fire for replays of region-sliced sounds while `IsPlaying` showed them (field case). Count `IsPlaying` rising edges or count in your own play wrapper.
- **"Famous" platform sound is the wrong recording** -> most Creator Store copies titled as a classic sound were different recordings (field case). Some classics ship with the client by content path (`rbxasset://sounds/oof.ogg`).
- **Walls muffle `AudioEmitter`s but not a `Sound`** -> acoustic simulation is live in published games for the audio API only (out of beta 2026-09-22). `Sound` support ("Sounds Use Wiring") is a Studio-only beta since 2026-11-24 <!-- temporal: 2026-11 -->. Put occluded sources on the audio API, or keep raycast muffling for `Sound`s (§2).

## Limits

| Item | Value |
|---|---|
| Upload file | `.mp3`/`.ogg`/`.wav`/`.flac`, single track, < 20 MB, < 7 min, <= 48 kHz, mono/stereo/3.0/5.1 |
| Upload quota | 100 per 30 days unverified, 2,000 per 30 days ID-verified; moderated before others can hear it |
| `Sound.Volume`, `AudioPlayer.Volume` | 0-10; `Sound` default 0.5; > 1 clipped in a field case |
| `AudioEmitter.DistanceAttenuationMode` | default `Custom` (curve from `SetDistanceAttenuation`); presets use `DistanceAttenuationBounds`, default 4-10,000 studs |
| `AudioTextToSpeech.Text` | 300 characters per request; `AutoLocalize` defaults `true` (translates and re-voices; set `false` for verbatim names) |
| `AudioStreamReader` / `AudioStreamWriter` | Studio-only, not in Team Create: tooling, not gameplay |
| Leveling (field working set) | music ~ -28.5 LUFS effective, ambience ~5 dB under music, effects ~ -18 LUFS per take, true peak <= -3 dBTP; `Volume = 10^((target - LUFS) / 20)`; slices < 0.4 s gate to ~ -70 LUFS, level them by peak |

## 1. Assets and permissions

- Upload through Asset Manager, Creator Dashboard or Open Cloud `assets/v1` (`assetType: Audio`; a group `creator` makes it a group asset). Studio transcodes on import; an import error usually means the transcode rejected the file (old tools write bad headers).
- Uploads are classified as sound effect or song; a song can show on the game page only if the uploader is ID-verified and it passes moderation, copyright and play-count checks.
- Licensed library sounds in the Creator Store can be used by id without uploading; search with the library's exact title shape (descriptive queries mostly return ripped game audio). Newer music uploads carry album/artist fields: the album holds main, underscore, short and sting cuts. Screen "instrumental" picks for speech. Prefer mono effect takes: one stereo file was 14 dB louder on one side and stayed panned on flat voices (field case).

## 2. Acoustic simulation and occlusion

- `SoundService.AcousticSimulationEnabled` (global) plus `AcousticSimulationEnabled` on the `AudioEmitter` and `AudioListener` adds occlusion, diffraction and reverberation; the global switch off overrides both. `AudioEmitter.SimulationFidelity` trades detail for cost; when emitter and listener disagree, the less detailed one wins. Profile dense scenes (many NPC emitters).
- Fallback for a few important sources: a few times a second, ray from the listener to the source; when blocked, ease volume down and cut highs (`AudioEqualizer` / `EqualizerSoundEffect`), never switch hard. Interior TVs and radios stacked through walls and many car alarms fired at once (field case): cap concurrent instances of one ambient or alarm sound.
