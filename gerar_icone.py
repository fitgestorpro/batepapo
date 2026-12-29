#!/usr/bin/env python3
# ============================================================
# Gera o ícone do BatePapo (assets/icon/icon.png, 1024x1024).
# Roda na nuvem, dentro do fluxo de compilação — assim o ícone
# entra no APK sem a gente precisar subir imagem pronta.
# Desenho: fundo índigo, balão de conversa coral com rabinho
# e três bolinhas brancas (de "digitando").
# ============================================================
import os

from PIL import Image, ImageDraw

TAM = 1024
INDIGO = (0x2E, 0x2A, 0x72)
CORAL = (0xD9, 0x48, 0x2B)
BRANCO = (255, 255, 255)

img = Image.new("RGB", (TAM, TAM), INDIGO)
d = ImageDraw.Draw(img)

# Balão de conversa (retângulo arredondado + rabinho).
d.rounded_rectangle([212, 262, 812, 742], radius=130, fill=CORAL)
d.polygon([(322, 730), (322, 892), (522, 742)], fill=CORAL)

# Três bolinhas brancas.
for cx in (392, 512, 632):
    d.ellipse([cx - 52, 502 - 52, cx + 52, 502 + 52], fill=BRANCO)

destino = os.path.join("assets", "icon", "icon.png")
os.makedirs(os.path.dirname(destino), exist_ok=True)
img.save(destino)
print("Ícone gerado em", destino)
