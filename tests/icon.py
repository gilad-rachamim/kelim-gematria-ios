# אייקון: אריח אות "א" עם צל קשיח על צהוב. הרצה: python tests/icon.py
from PIL import Image, ImageDraw, ImageFont
S = 2048
img = Image.new('RGB', (S, S), (255, 217, 51))
d = ImageDraw.Draw(img)
ink = (18, 17, 13)
d.rounded_rectangle((300, 480, 1620, 1800), radius=220, fill=ink)
d.rounded_rectangle((430, 300, 1750, 1620), radius=220, fill=(255, 251, 234), outline=ink, width=60)
f = ImageFont.truetype('C:/Windows/Fonts/davidbd.ttf', 1150)
box = d.textbbox((0, 0), 'א', font=f)
d.text((1090 - (box[0] + box[2]) / 2, 900 - (box[1] + box[3]) / 2), 'א', font=f, fill=ink)
small = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 230)
d.text((600, 1330), '1', font=small, fill=ink)
img.resize((1024, 1024), Image.LANCZOS).save('Assets.xcassets/AppIcon.appiconset/icon.png')
