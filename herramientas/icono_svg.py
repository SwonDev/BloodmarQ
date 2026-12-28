import math
def sq(n,cx=512,cy=512,r=412,k=5.0):
    P=[]
    for i in range(n):
        a=2*math.pi*i/n; c,s=math.cos(a),math.sin(a); P.append((cx+r*math.copysign(abs(c)**(2/k),c),cy+r*math.copysign(abs(s)**(2/k),s)))
    d='M%.1f,%.1f'%P[0]
    for i in range(n):  # Catmull-Rom a Bézier: curva lisa con pocos puntos
        p0,p1,p2,p3=P[i-1],P[i],P[(i+1)%n],P[(i+2)%n]
        d+='C%.1f,%.1f %.1f,%.1f %.1f,%.1f'%(p1[0]+(p2[0]-p0[0])/6,p1[1]+(p2[1]-p0[1])/6,p2[0]-(p3[0]-p1[0])/6,p2[1]-(p3[1]-p1[1])/6,*p2)
    return d+'Z'
Q='M585,670A238,238 0 1 1 655,621C704,662 716,716 693,776C680,726 641,684 585,670Z'
H='M400,412A90,90 0 0 1 580,412L580,538Q580,556 565,545L499,495Q490,488 481,495L415,545Q400,556 400,538Z'
G='M693,776C696,800 732,822 732,856A39,39 0 1 1 654,856C654,822 690,800 693,776Z'
S=sq(72)
svg=f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
<defs>
<path id="placa" d="{S}"/><path id="q" d="{Q}"/><path id="hueco" d="{H}"/><path id="gota" d="{G}"/>
<clipPath id="cp"><use href="#placa"/></clipPath><clipPath id="cq"><use href="#q"/></clipPath><clipPath id="ch"><use href="#hueco"/></clipPath><clipPath id="cg"><use href="#gota"/></clipPath>
<radialGradient id="sangre" cx=".34" cy=".2" r=".95"><stop offset="0" stop-color="#ff3a4c"/><stop offset=".28" stop-color="#e30d28"/><stop offset=".62" stop-color="#a80418"/><stop offset="1" stop-color="#4d010b"/></radialGradient>
<linearGradient id="lustre" x1="0" y1="0" x2=".25" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".62"/><stop offset=".55" stop-color="#ff9aa4" stop-opacity=".22"/><stop offset="1" stop-color="#ff5c6e" stop-opacity=".02"/></linearGradient>
<linearGradient id="filo" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffc3c9"/><stop offset=".3" stop-color="#ff4a5e" stop-opacity=".55"/><stop offset=".75" stop-color="#ff2a42" stop-opacity=".35"/><stop offset="1" stop-color="#ff7a88"/></linearGradient>
<radialGradient id="hueso" cx=".33" cy=".22" r=".95"><stop offset="0" stop-color="#fffefc"/><stop offset=".45" stop-color="#fbf1ea"/><stop offset=".8" stop-color="#e6d0c6"/><stop offset="1" stop-color="#c79f95"/></radialGradient>
<linearGradient id="hondo" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2b0006"/><stop offset=".6" stop-color="#6d0413"/><stop offset="1" stop-color="#a30a1f"/></linearGradient>
<radialGradient id="perla" cx=".4" cy=".55" r=".75"><stop offset="0" stop-color="#ff5265"/><stop offset=".45" stop-color="#e60f2a"/><stop offset="1" stop-color="#7c0314"/></radialGradient>
<filter id="b4" filterUnits="userSpaceOnUse" x="-100" y="-100" width="1300" height="1300"><feGaussianBlur stdDeviation="4"/></filter><filter id="b9" filterUnits="userSpaceOnUse" x="-100" y="-100" width="1300" height="1300"><feGaussianBlur stdDeviation="9"/></filter><filter id="b20" filterUnits="userSpaceOnUse" x="-100" y="-100" width="1300" height="1300"><feGaussianBlur stdDeviation="20"/></filter><filter id="b40" filterUnits="userSpaceOnUse" x="-100" y="-100" width="1300" height="1300"><feGaussianBlur stdDeviation="40"/></filter>
</defs>
<use href="#placa" fill="#000" opacity=".38" transform="translate(0 12)" filter="url(#b9)"/>
<use href="#placa" fill="url(#sangre)"/>
<g clip-path="url(#cp)">
<path d="M60,640C240,520 330,820 560,800S860,560 980,640V1000H60Z" fill="#5a010d" opacity=".55" filter="url(#b40)"/>
<path d="M70,720C260,650 380,900 620,880S880,700 980,760" fill="none" stroke="#ff4058" stroke-width="34" opacity=".5" filter="url(#b20)"/>
<path d="M120,330C120,190 200,122 340,122H690C830,122 900,190 902,318C840,300 770,214 640,190C440,152 250,200 176,300C150,336 122,370 120,330Z" fill="url(#lustre)"/>
<path d="M172,262C196,196 246,158 318,150" fill="none" stroke="#fff" stroke-width="30" stroke-linecap="round" filter="url(#b4)"/>
<path d="M776,172C822,186 850,212 866,254" fill="none" stroke="#fff" stroke-width="16" stroke-linecap="round" opacity=".9" filter="url(#b4)"/>
<path d="M150,690C152,770 176,824 226,862" fill="none" stroke="#ffd0d5" stroke-width="13" stroke-linecap="round" opacity=".8" filter="url(#b4)"/>
<path d="M330,893C420,905 520,905 600,899" fill="none" stroke="#ff8f9b" stroke-width="12" stroke-linecap="round" opacity=".75" filter="url(#b4)"/>
<use href="#placa" fill="none" stroke="#3a0008" stroke-width="44" opacity=".5" filter="url(#b20)"/>
<use href="#placa" fill="none" stroke="url(#filo)" stroke-width="9"/>
</g>
<g transform="translate(-61 -83) scale(1.17)">
<use href="#q" fill="#2a0005" opacity=".75" transform="translate(12 30)" filter="url(#b20)"/>
<use href="#q" fill="#1c0003" opacity=".7" transform="translate(3 8)" filter="url(#b4)"/>
<use href="#gota" fill="#1c0003" opacity=".6" transform="translate(5 12)" filter="url(#b9)"/>
<use href="#gota" fill="url(#perla)"/>
<g clip-path="url(#cg)"><path d="M676,838C673,858 678,872 690,880" fill="none" stroke="#fff" stroke-width="10" stroke-linecap="round" filter="url(#b4)" opacity=".95"/><path d="M722,850C722,872 710,886 696,891" fill="none" stroke="#ff9aa6" stroke-width="7" stroke-linecap="round" opacity=".7"/></g>
<use href="#q" fill="url(#hueso)"/>
<g clip-path="url(#cq)">
<use href="#q" fill="none" stroke="#9b5a55" stroke-width="40" opacity=".55" transform="translate(-9 -13)" filter="url(#b9)"/>
<path d="M693,790C684,735 660,700 628,680" fill="none" stroke="#e01530" stroke-width="30" opacity=".9" filter="url(#b9)"/>
<path d="M296,420C308,330 372,262 462,246" fill="none" stroke="#fff" stroke-width="40" stroke-linecap="round" filter="url(#b4)"/>
<path d="M664,360C688,408 692,462 680,512" fill="none" stroke="#fff" stroke-width="17" stroke-linecap="round" opacity=".95" filter="url(#b4)"/>
<path d="M352,586C388,628 440,650 500,650" fill="none" stroke="#fff" stroke-width="15" stroke-linecap="round" opacity=".8" filter="url(#b4)"/>
<use href="#hueco" fill="none" stroke="#a97d74" stroke-width="22" opacity=".55" filter="url(#b9)"/>
</g>
<use href="#hueco" fill="url(#hondo)"/>
<g clip-path="url(#ch)"><use href="#hueco" fill="none" stroke="#120002" stroke-width="34" transform="translate(6 12)" opacity=".9" filter="url(#b9)"/><path d="M414,560L490,502L566,560" fill="none" stroke="#ff4a60" stroke-width="10" opacity=".55" filter="url(#b4)"/></g>
<use href="#hueco" fill="none" stroke="#fff" stroke-width="3" opacity=".75"/>
</g></svg>'''
open('empaquetado/BloodmarQ.svg','w').write(svg); print(len(svg))
