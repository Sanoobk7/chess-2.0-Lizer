"""App icons: the Sol and Luna kings back to back on split stone."""
import sys; from PIL import Image
A='assets/sprites/'; 
def comp(n,bg=True,inset=0):
    im=Image.new('RGBA',(64,64),(0,0,0,0)); 
    if bg:
        for y in range(64):
            for x in range(64): im.putpixel((x,y),((0x52,0x35,0x37,255) if x+y<63 else (0x22,0x23,0x44,255)) if abs(x+y-63)>1 else (0xf7,0xcc,0x5c,255))
    if n!='bg':
        for k,x in(('sol_king',4),('luna_king',21)):
            p=Image.open(A+f'pieces/{k}.png'); im.alpha_composite(p,(x,5)) if n=='fg' else im.alpha_composite(p,(x,6))
    return im
comp('full').resize((192,192),0).save('icon.png')
comp('bg').resize((432,432),0).save('assets/sprites/ui/icon_background.png')
f=Image.new('RGBA',(432,432),(0,0,0,0)); g=comp('fg',False).resize((256,256),0); f.alpha_composite(g,(88,88)); f.save('assets/sprites/ui/icon_foreground.png')
