# Clip anime foot de 20 s avec ComfyUI (gratuit)

Prérequis : ComfyUI installé avec `installer-windows.ps1` ou `installer-linux.sh`, carte NVIDIA.
La photo de ton fils reste sur ton PC. Elle n'est pas dans ce dépôt.

## Étape 1. Transformer la photo en personnage anime

1. Lance ComfyUI.
2. Workflow > Browse Templates > Image. Prends un modèle d'édition d'image (Qwen-Image-Edit ou Flux Kontext, selon ce qui est proposé).
3. Charge la photo dans le nœud « Load Image ».
4. Colle ce prompt :

```
Transform this boy into a Japanese sports anime character, keep his face, smile, hair and skin tone.
He wears a dark blue football jersey with number 10 and white shorts, standing on a stadium pitch at night.
Sharp clean line art, high contrast cel shading, intense glowing eyes, blue energy aura, dramatic lighting.
Vertical 9:16 full body shot.
```

5. Lance. Recommence jusqu'à ce que la ressemblance te plaise. Garde cette image : c'est `image_depart.png`.

## Étape 2. Générer 4 clips de 5 s

1. Workflow > Browse Templates > Video > Wan 2.2 image-to-video.
   - Moins de 16 Go de VRAM : prends la version 5B (TI2V).
   - 16 Go ou plus : la version 14B donne une meilleure image.
2. Format 9:16 (par exemple 480 x 832), 81 images à 16 im/s = environ 5 s.
3. Clip 1 : charge `image_depart.png`, colle le prompt 1, lance.
4. Clips suivants : prends la **dernière image** du clip précédent comme image de départ (sauvegarde-la avec un nœud « Save Image » branché sur la dernière frame, ou fais une capture). Ça garde la continuité.
5. Nomme les vidéos `clip1.mp4` à `clip4.mp4` dans un même dossier.

Ajoute ce texte au champ négatif pour chaque clip :
```
realistic photo, blurry, deformed face, extra limbs, text, logo, watermark
```

### Les 4 prompts

**Clip 1. L'entrée**
```
Anime style. The boy walks onto the night stadium pitch, camera slowly pushes in on his face,
he looks up with a confident smile, blue aura flickers around him, stadium lights flare.
```

**Clip 2. Le dribble**
```
Anime style. The boy sprints with the ball, dribbling past defenders shown as dark silhouettes,
speed lines in the background, dynamic tracking camera, grass flying.
```

**Clip 3. L'éveil**
```
Anime style. Extreme close-up on the boy's eyes, they ignite with glowing blue light,
the background shatters into puzzle pieces, intense dramatic moment, slow motion.
```

**Clip 4. La frappe**
```
Anime style. The boy strikes the ball with full power in slow motion, shockwave and blue energy trail,
the ball rockets into the top corner of the net, he celebrates with arms wide open, camera spins around him.
```

## Étape 3. Assembler les 20 s

Il faut ffmpeg (Windows : `winget install Gyan.FFmpeg`, Linux : `sudo apt install ffmpeg`).
Mets le script d'assemblage dans le dossier des clips et lance-le :

- Windows : double-clic sur `assembler.bat`
- Linux : `bash assembler.sh`

Résultat : `anime_foot_20s.mp4`.

## Si ça coince

- « Out of memory » : baisse la résolution (480 x 832) ou passe au modèle 5B.
- Le visage change d'un clip à l'autre : réduis les mouvements de caméra dans le prompt, et repars toujours de la dernière image du clip précédent.
- Temps de calcul : compte plusieurs minutes par clip, plus si ta carte est modeste.
