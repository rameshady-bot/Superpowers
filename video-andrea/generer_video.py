#!/usr/bin/env python3
"""Vidéo de départ. Usage : python3 generer_video.py
Photos : déposer les images dans photos/ (ordre alphabétique : 01.jpg, 02.png...).
Musique (facultatif) : déposer musique.mp3 à côté de ce script.
Textes : modifier config.json."""
import json, math, subprocess, sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageOps

ICI = Path(__file__).resolve().parent
W, H, FPS = 1920, 1080, 30
ROUGE, NOIR, BLANC, GRIS = (232, 26, 59), (51, 51, 51), (255, 255, 255), (240, 240, 240)
CFG = json.loads((ICI / "config.json").read_text(encoding="utf-8"))

def police(taille, gras=True):
    for nom in (["trebucbd.ttf", "DejaVuSans-Bold.ttf"] if gras else ["trebuc.ttf", "DejaVuSans.ttf"]):
        for d in ["/usr/share/fonts/truetype/msttcorefonts", "/usr/share/fonts/truetype/dejavu", "C:/Windows/Fonts", "/Library/Fonts"]:
            p = Path(d) / nom
            if p.exists():
                return ImageFont.truetype(str(p), taille)
    return ImageFont.load_default()

def ease(t):  # 0..1 -> 0..1 adouci
    t = max(0.0, min(1.0, t)); return 1 - (1 - t) ** 3

def texte_centre(d, y, txt, f, couleur, alpha=1.0, fond=None):
    bw = d.textlength(txt, font=f)
    c = tuple(int(fond[i] + (couleur[i] - fond[i]) * alpha) for i in range(3)) if fond else couleur
    d.text(((W - bw) / 2, y), txt, font=f, fill=c)

def couper(d, txt, f, largeur):
    mots, lignes, cur = txt.split(), [], ""
    for m in mots:
        essai = (cur + " " + m).strip()
        if d.textlength(essai, font=f) <= largeur: cur = essai
        else: lignes.append(cur); cur = m
    return lignes + [cur]

# ---------- scènes : chacune renvoie (durée_s, fonction(t) -> Image) ----------
PORTRAIT = MASQUE = None
if (ICI / "portrait.jpg").exists():
    PORTRAIT = ImageOps.fit(ImageOps.exif_transpose(Image.open(ICI / "portrait.jpg")).convert("RGB"), (300, 300), Image.LANCZOS)
    MASQUE = Image.new("L", (300, 300), 0); ImageDraw.Draw(MASQUE).ellipse([0, 0, 299, 299], fill=255)

def scene_intro():
    f1, f2, f3 = police(150), police(64), police(46, False)
    def rend(t):
        im = Image.new("RGB", (W, H), ROUGE); d = ImageDraw.Draw(im)
        a = ease(t / 1.0); dy = int(60 * (1 - a))
        if PORTRAIT is not None:
            im.paste(Image.blend(Image.new("RGB", PORTRAIT.size, ROUGE), PORTRAIT, a), ((W - 300) // 2, 30), MASQUE)
        texte_centre(d, 360 + dy, CFG["prenom"], f1, BLANC, a, ROUGE)
        b = ease((t - 0.8) / 0.8)
        texte_centre(d, 570, f'{CFG["annee_arrivee"]}  →  {CFG["annee_depart"]}', f2, BLANC, b, ROUGE)
        c = ease((t - 1.6) / 0.8)
        texte_centre(d, 700, CFG["intro_sous_titre"], f3, BLANC, c, ROUGE)
        return im
    return 5.0, rend

def scene_frise():
    items, fy, ft = CFG["frise"], police(60), police(40, False)
    pas = 1.6; duree = pas * len(items) + 1.5
    x0, x1, yl = 160, W - 160, 420
    def rend(t):
        im = Image.new("RGB", (W, H), BLANC); d = ImageDraw.Draw(im)
        prog = ease(t / (pas * len(items)))
        d.line([(x0, yl), (x0 + (x1 - x0) * prog, yl)], fill=NOIR, width=6)
        n = len(items); actif = min(int(t / pas), n - 1)
        for i, (an, _) in enumerate(items):
            x = x0 + (x1 - x0) * i / (n - 1)
            if t >= i * pas:
                r = 18 if i != actif else 26
                d.ellipse([x - r, yl - r, x + r, yl + r], fill=ROUGE if i == actif else NOIR)
                bw = d.textlength(an, font=fy)
                d.text((x - bw / 2, yl - 120), an, font=fy, fill=ROUGE if i == actif else NOIR)
        _, leg = items[actif]; a = ease((t - actif * pas) / 0.5)
        for k, ligne in enumerate(couper(d, leg, ft, 1400)):
            texte_centre(d, 600 + k * 56, ligne, ft, NOIR, a, BLANC)
        return im
    return duree, rend

def charger_photos():
    exts = {".jpg", ".jpeg", ".png", ".webp"}
    return sorted(p for p in (ICI / "photos").iterdir() if p.suffix.lower() in exts)

def scene_photo(chemin, legende, idx):
    fl = police(54)
    if chemin:
        src = ImageOps.exif_transpose(Image.open(chemin)).convert("RGB")
        from PIL import ImageFilter, ImageEnhance
        fond = ImageEnhance.Brightness(ImageOps.fit(src, (W, H)).filter(ImageFilter.GaussianBlur(40))).enhance(0.6)
        r = min(W * 0.94 / src.width, H * 0.94 / src.height)
        net = src.resize((int(src.width * r), int(src.height * r)), Image.LANCZOS)
    duree = 5.5
    def rend(t):
        if chemin:
            z = 1.0 + 0.05 * ease(t / duree)  # zoom lent, image entière
            ph = net.resize((int(net.width * z), int(net.height * z)), Image.BILINEAR)
            im = fond.copy(); im.paste(ph, ((W - ph.width) // 2, (H - ph.height) // 2))
        else:
            im = Image.new("RGB", (W, H), GRIS); d0 = ImageDraw.Draw(im)
            d0.rectangle([360, 140, W - 360, H - 260], outline=ROUGE, width=8)
            texte_centre(d0, 440, f"PHOTO {idx + 1} ICI", police(90), ROUGE)
            texte_centre(d0, 560, "Déposer l'image dans le dossier photos/", police(36, False), NOIR)
        d = ImageDraw.Draw(im, "RGBA")
        if legende:
            a = ease((t - 0.4) / 0.6); lignes = couper(d, legende, fl, 1500)
            hb = 70 * len(lignes) + 50
            d.rectangle([0, H - hb - 40, W, H - 40], fill=(232, 26, 59, int(220 * a)))
            for k, l in enumerate(lignes):
                texte_centre(d, H - hb - 15 + k * 70, l, fl, BLANC)
        return im
    return duree, rend

def scene_message(auteur, msg):
    fm, fa = police(62), police(42, False)
    def rend(t):
        im = Image.new("RGB", (W, H), NOIR); d = ImageDraw.Draw(im)
        a = ease(t / 0.8)
        lignes = couper(d, f"« {msg} »", fm, 1500); y0 = 420 - 40 * len(lignes)
        for k, l in enumerate(lignes):
            texte_centre(d, y0 + k * 86, l, fm, BLANC, a, NOIR)
        b = ease((t - 0.8) / 0.6)
        texte_centre(d, y0 + len(lignes) * 86 + 50, auteur, fa, ROUGE, b, NOIR)
        return im
    return 4.0, rend

def scene_outro():
    f1, f2 = police(140), police(52, False)
    def rend(t):
        im = Image.new("RGB", (W, H), ROUGE); d = ImageDraw.Draw(im)
        s = ease(t / 1.2)
        texte_centre(d, 360 + int(50 * (1 - s)), CFG["outro"], f1, BLANC, s, ROUGE)
        texte_centre(d, 600, CFG["signature"], f2, BLANC, ease((t - 1.2) / 0.8), ROUGE)
        fondu = ease((t - 5.0) / 1.0)  # fondu au noir final
        if fondu > 0: im = Image.blend(im, Image.new("RGB", (W, H), (0, 0, 0)), fondu)
        return im
    return 6.0, rend

def main():
    photos = charger_photos(); legs = CFG["legendes_photos"]
    n = max(len(photos), len(legs))
    scenes = [scene_intro(), scene_frise()]
    for i in range(n):
        scenes.append(scene_photo(photos[i] if i < len(photos) else None, legs[i] if i < len(legs) else "", i))
    scenes += [scene_message(a, m) for a, m in CFG["messages"]] + [scene_outro()]
    total = sum(s[0] for s in scenes)
    sortie = ICI / "depart_andrea.mp4"; musique = ICI / "musique.mp3"
    cmd = ["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-"]
    if musique.exists():
        cmd += ["-i", str(musique), "-af", f"volume=0.8,afade=t=out:st={total - 3:.2f}:d=3", "-shortest", "-c:a", "aac", "-b:a", "192k"]
    cmd += ["-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "20", "-preset", "medium", str(sortie)]
    ff = subprocess.Popen(cmd, stdin=subprocess.PIPE)
    precedente = None; trans = int(0.4 * FPS)
    for duree, rend in scenes:
        nb = int(duree * FPS)
        for k in range(nb):
            im = rend(k / FPS)
            if precedente is not None and k < trans:  # fondu enchaîné
                im = Image.blend(precedente, im, k / trans)
            ff.stdin.write(im.tobytes())
        precedente = im
    ff.stdin.close(); ff.wait()
    print(f"OK : {sortie} ({total:.0f} s, {len(photos)} photo(s) trouvée(s), {n - len(photos)} emplacement(s) vide(s))")

if __name__ == "__main__":
    main()
