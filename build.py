# Campus geometry. X east, Z south, Y up in metres. Run with Python 3.12.
from math import *
import random,struct,json
from pathlib import Path
from collections import defaultdict
R=random.Random(71); rand=R.uniform; pick=R.choice
out=Path(__file__).parent/'Campus'/'data'
out.mkdir(exist_ok=True,parents=True)
parts=defaultdict(lambda: (bytearray(),bytearray(),bytearray(),bytearray()))
solids=[];signs=[];plan=[];stairs=[]
cream='ffefd2';white='fff9ee';red='c23d38';wine='922938';brick='d5826b';brick2='b46154';navy='243954';stone='a7acb2';grass='91bb60';pine='337557';wood='8a5142';gold='ffc858';glass=['40758a','507f92','54879c','42657c','395873','6fa2af']
def rgb(c):
 return bytes.fromhex(c) if type(c)==str else c
def tint(c,n):
 return bytes(min(255,int(j*n)) for j in rgb(c))
def sub(a,b):return tuple(x-y for x,y in zip(a,b))
def cross(a,b):return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def unit(a):
 l=hypot(*a) or 1
 return tuple(x/l for x in a)
pack3=struct.Struct('<fff').pack
tri=struct.Struct('<III').pack
quad=struct.Struct('<IIIIII').pack
model_key=None
def face(p,c,normal=None):
 a,b,d=p[:3]
 v,n,k,i=parts[model_key or (int(a[0]//45),int(a[2]//45))]
 j=len(v)//12
 for t in p:v.extend(pack3(*t))
 n.extend(pack3(*(normal or unit(cross(sub(b,a),sub(d,a)))))*len(p))
 k.extend(rgb(c)*len(p))
 i.extend(tri(j,j+2,j+1) if len(p)==3 else quad(j,j+2,j+1,j,j+3,j+2))
def hit(x,y,z,w,h,d):solids.append([x,y,z,w,h,d])
def box(x,y,z,w,h,d,c,solid=False):
 l,r=x-w/2,x+w/2;b,t=y-h/2,y+h/2;u,f=z-d/2,z+d/2
 a=(l,b,f);e=(r,b,f);g=(r,t,f);j=(l,t,f);A=(l,b,u);E=(r,b,u);G=(r,t,u);J=(l,t,u)
 face([a,e,g,j],c,(0,0,1));face([E,A,J,G],c,(0,0,-1));face([e,E,G,g],c,(1,0,0));face([A,a,j,J],c,(-1,0,0));face([j,g,G,J],c,(0,1,0))
 if b>.1:face([A,E,e,a],tint(c,.85),(0,-1,0))
 if solid:hit(x,y,z,w,h,d)
def pad(x,z,w,d,c,y=.015):
 face([(x-w/2,y,z+d/2),(x+w/2,y,z+d/2),(x+w/2,y,z-d/2),(x-w/2,y,z-d/2)],c,(0,1,0))
def oval(x,y,z,w,d,c,N=20):
 for i in range(N):
  a=i*tau/N;b=(i+1)*tau/N
  face([(x,y,z),(x+cos(b)*w,y,z+sin(b)*d),(x+cos(a)*w,y,z+sin(a)*d)],c,(0,1,0))
def pipe(a,b,r,c,end=None,N=8):
 v=unit(sub(b,a));u=unit(cross(v,(1,0,0) if abs(v[0])<.8 else (0,1,0)));w=cross(v,u)
 p=[];q=[]
 for i in range(N):
  t=i*tau/N
  f=[s*cos(t)+l*sin(t) for s,l in zip(u,w)]
  p.append(tuple(a[j]+r*f[j] for j in range(3)));q.append(tuple(b[j]+(end if end!=None else r)*f[j] for j in range(3)))
 for i in range(N):
  face([p[i-1],p[i],q[i],q[i-1]],c)
  face([b,q[i-1],q[i]],c)
def pole(x,y,z,h,r,c,n=10):pipe((x,y,z),(x,y+h,z),r,c,None,n)
def orb(x,y,z,w,h,d,c,N=8,K=5,noise=0,earth=False):
 p=[]
 for j in range(K+1):
  b=pi*(j/K-.5);q=[]
  for i in range(N):
   a=tau*i/N;v=1+rand(-noise,noise) if j>0 and j<K else 1
   q.append((x+w*v*cos(b)*cos(a),y+h*v*sin(b),z+d*v*cos(b)*sin(a)))
  if p:
   for i in range(N):
    col=c
    if earth:
     g=sin(i*.41+j*.51)+sin(i*.78-j*.41)+sin(i*.26+j*1.1)
     col=('fff3ce' if j>=K-1 else ('8ac68d' if g>1.15 else ('52b8de' if j>K/2 else '2894c8')))
    elif noise:col=tint(c,rand(.93,1.05)*(.8+.26*j/K))
    f=[p[i-1],q[i-1],q[i],p[i]]
    if j==1:f.pop()
    if j==K:f.pop(2)
    face(f,col)
  p=q
def sign(x,y,z,s,size=.7,c=white,rot=0,font=0):signs.append([x,y,z,s,size,c,rot,font])
def panel(x,y,z,w,h,c,side=1):
 points=[(x-w/2,y-h/2,z),(x+w/2,y-h/2,z),(x+w/2,y+h/2,z),(x-w/2,y+h/2,z)]
 face(points if side>0 else points[::-1],c)
def window(x,y,z,w,h,s=1,bars=2):
 # Aluminium reveal, stone sill with drip edge, and a recessed sash.
 for side in (-1,1):
  box(x+side*(w/2+.044),y,z+s*.066,.088,h+.12,.14,'e7e0d0')
 box(x,y+h/2+.048,z+s*.075,w+.21,.096,.16,'e9e3d7')
 box(x,y-h/2-.053,z+s*.104,w+.29,.108,.238,'c3bbae')
 box(x,y-h/2-.11,z+s*.175,w+.18,.024,.048,'857f79')
 panel(x,y,z+s*.04,w,h,pick(glass),s)
 box(x,y+h*.22,z+s*.073,w,.057,.06,white)
 for i in range(1,bars):box(x-w/2+w*i/bars,y,z+s*.074,.058,h,.072,white)
def arch(x,y,z,w,h):
 for r,col,o in [(w/2+.18,cream,0),(w/2,'315670',.05)]:
  panel(x,y+h/2,z+o,r*2,h,col)
  for i in range(24):
   a=pi*i/24;b=pi*(i+1)/24
   face([(x,y+h,z+o),(x+r*cos(a),y+h+r*sin(a),z+o),(x+r*cos(b),y+h+r*sin(b),z+o)],col)
 for i in range(-2,3):
  dx=w*i/6;hh=h+sqrt((w/2)**2-dx*dx)
  panel(x+dx,y+hh/2,z+.08,.072,hh,white)
 for i in range(1,8):panel(x,y+h*i/7,z+.09,w,.072,white)
 for i in range(1,6):
  a=pi*i/6
  pipe((x,y+h,z+.1),(x+w/2*cos(a),y+h+w/2*sin(a),z+.1),.042,white,N=5)
def building(x,z,w,d,l,name='',c=brick,story=3.6,blank_west=False,blank_south=False):
 h=l*story;plan.append([x,z,w,d])
 box(x,h/2,z,w,h,d,c,True)
 box(x,h+.12,z,w+.64,.25,d+.64,cream)
 box(x,h+.34,z,w,.28,d,'927570')
 pad(x,z,w-1,d-1,'88858a',h+.49)
 box(x,.28,z,w+.18,.56,d+.18,tint(c,.78))
 n=max(2,int(w/3.65))
 for j in range(l):
  y=story*(j+.55)
  for s in [-1,1]:
   for i in range(n):
    X=x+w*((i+.5)/n-.5)
    if not (blank_south and s==1):window(X,y,z+s*d/2,w/n*.62,1.81,s)
   if blank_west and s==-1 and j==0:continue
   for i in range(max(1,int(d/5))):
    Z=z+d*((i+.5)/max(1,int(d/5))-.5)
    box(x+s*(w/2+.03),y,Z,.1,1.98,2.35,cream)
    box(x+s*(w/2+.1),y,Z,.05,1.74,2.1,pick(glass))
    box(x+s*(w/2+.14),y,Z,.05,1.74,.085,white)
    box(x+s*(w/2+.14),y-.95,Z,.34,.10,2.5,'cec6b8')
    box(x+s*(w/2+.14),y+.46,Z,.046,.058,2.1,white)
  box(x,(j+1)*story-.2,z,w+.23,.135,d+.23,tint(c,1.12))
 if name:
  Z=z+d/2
  box(x,1.58,Z+.21,5.4,3.16,.38,navy)
  for i in range(-2,3):box(x+i*1.12,1.45,Z+.42,.07,2.9,.09,cream)
  box(x,3.45,Z+1.13,7,.34,2.4,cream)
  for s in [-1,1]:pole(x+s*3,0,Z+2,3.45,.18,white)
  box(x,4.18,Z+2.12,6.8,1.22,.25,wine)
  sign(x,4.19,Z+2.29,name,.82,cream)
trees=[]
def tree(x,z,h=7,pink=False,willow=False,lift=0):
 trees.append([round(x,2),round(z,2),round(h,2),1 if pink else 0,1 if willow else 0,round(lift,2)])
 hit(x,1.3,z,.4,2.6,.4)
def hedge(x,z,w,d):
 box(x,.36,z,w,.69,d,'478157',True)
 for i in range(ceil(max(w,d)/1.6)):
  a=(i+.5)/ceil(max(w,d)/1.6)-.5
  X=x+(w*a if w>d else 0)
  Z=z+(d*a if d>w else 0)
  # Keep the same random sequence for the rest of the campus.
  col=pick(['629c54','6da64d','559452'])
  orb(X,.675,Z,.94 if w>d else .57,.374,.57 if w>d else .94,tint(col,.76),6,3,.1)
  rng=random.Random(int(10000*X+100*Z))
  for j in range(540):
   angle=rng.uniform(0,tau)
   up=rng.uniform(-.48,1.)
   radial=sqrt(1-up*up)
   rx,rz=cos(angle)*radial,sin(angle)*radial
   cx=X+rx*(.926 if w>d else .553)
   cz=Z+rz*(.553 if w>d else .926)
   cy=.662+.376*up
   t=angle+rng.uniform(-1.4,1.4)
   h=rng.uniform(.026,.097)
   r=rng.uniform(.04,.096)
   dx,dz=r*cos(t),r*sin(t)
   leaf=tint(rng.choice(['4c763f','578b4a','7d9f43','839f59','3c703d']),.80+.21*up)
   face([(cx,cy,cz),(cx+dx*.48-dz*.39,cy+h*.69,cz+dz*.48+dx*.39),(cx+dx,cy+h,cz+dz),(cx+dx*.48+dz*.39,cy+h*.69,cz+dz*.48-dx*.39)],leaf,unit((rx,up+.69,rz)))
def bench(x,z):
 for a in range(4):
  box(x,.49,z+a*.16,2.4,.115,.14,['af693d','be7744','b47343','c18050'][a])
  for side in [-1,1]:pole(x+.94*side,.547,z+a*.16,.006,.018,'816e57',6)
 for side in [-1,1]:
  X=x+side*.94
  box(X,.075,z+.23,.21,.09,.74,'343c42')
  for v in (-.02,.45):pole(X,.53,z+v,.213,.032,navy)
  pipe((X,.741,z-.018),(X,.741,z+.45),.036,navy)
 for a in range(2):box(x,.78+a*.21,z-.05,2.4,.17,.1,'c78046')
 for s in [-1,1]:box(x+s*.94,.26,z+.23,.12,.46,.62,navy);box(x+s*.94,.65,z-.11,.08,.8,.1,navy)
 hit(x,.42,z+.2,2.38,.85,.62)
street_lights=[]
def lamp(x,z):
 street_lights.append([x,z])
 pipe((x,0,z),(x,4.91,z),.102,navy,.065,16)
 for y,h,r,c in [(0,.14,.25,'343e41'),(.14,.44,.169,navy),(.56,.055,.193,'8d7654'),(.615,.14,.128,navy),(4.57,.043,.104,'ae8a56'),(4.71,.15,.153,navy),(4.949,.045,.409,'a78656'),(5.54,.063,.384,'a18154'),(5.89,.103,.073,'a88751')]:
  pole(x,y,z,h,r,c,16)
 for i in range(8):
  t=i*pi/4
  pole(x+.317*cos(t),4.98,z+.317*sin(t),.59,.019,'35434a',6)
 pole(x,4.86,z,.12,.44,navy);pole(x,4.98,z,.61,.31,'fff4ab')
 pipe((x,5.59,z),(x,5.89,z),.53,navy,.08)
def flag(x,y,z):
 pole(x,y,z,2.33,.034,stone)
 face([(x,y+1.4,z),(x+.66,y+1.24,z+.21),(x+.66,y+2.19,z+.21),(x,y+2.34,z)],'f42e46')
 face([(x+.66,y+1.24,z+.21),(x+1.35,y+1.38,z),(x+1.35,y+2.29,z),(x+.66,y+2.19,z+.21)],'e32141')

def guard_room(x,z,name):
 # Two windowed facades, facing west and south. Origin at the southwest corner.
 ivory='f2e2c8';base='425260';steel='c8d2d3';frame='154657';blue='155093';aqua='30948f'
 def B(u,y,v,w,h,d,c,solid=False):box(x+u,y,z+v,w,h,d,c,solid)
 def S(u,y,v,text,size,c=white,rot=0):sign(x+u,y,z+v,text,size,c,rot)
 plan.append([x+2.9,z-3.1,5.8,6.2])
 hit(x+2.9,1.95,z-3.10,5.8,3.90,6.2)
 B(2.9,.158,-3.1,5.86,.316,6.26,base)
 B(2.9,.32,-3.1,5.78,.06,6.18,'dfd5bc')
 B(5.7,1.78,-3.1,.2,3,6.2,ivory)
 B(2.9,1.78,-6.1,5.8,3,.2,ivory)
 for y,h in [(.59,.59),(2.94,.57)]:
  B(.1,y,-3.1,.2,h,6.2,ivory)
  B(2.9,y,-.1,5.8,h,.2,ivory)
 for Z,D in [(-5.48,1.44),(-.33,.66)]:B(.1,1.77,Z,.2,1.83,D,ivory)
 for X,W in [(.34,.68),(4.05,.42),(5.68,.24)]:B(X,1.77,-.1,W,1.83,.2,ivory)
 for y,h in [(.91,.096),(2.30,.058),(2.65,.095)]:
  B(.033,y,-2.71,.13,h,4.15,frame)
  B(2.26,y,-.028,3.21,h,.13,frame)
 for j in range(6):B(.033,1.79,-4.752+.818*j,.126,1.8,.062,frame)
 for j in range(5):B(.69+j*.786,1.79,-.028,.062,1.8,.126,frame)
 B(-.04,.91,-2.71,.52,.115,4.35,steel)
 B(2.26,.91,.046,3.37,.115,.50,steel)
 # Teal door and two short steps.
 B(4.91,1.496,-.014,1.32,2.38,.15,frame)
 B(4.91,1.796,.076,1.08,1.54,.034,'367780')
 B(4.91,1.89,.11,1.06,.1,.029,'b73d31')
 pole(x+4.54,1.09,z+.16,.4,.026,steel)
 B(4.91,.105,.41,1.82,.2,.89,'adb4b3',True)
 B(4.91,.232,.22,1.67,.16,.53,'dbd7c8',True)
 # Worktops, desk monitors, folders and the duty notice inside the booth.
 B(2.29,.71,-.685,3.22,.72,.62,'966249')
 B(2.29,1.10,-.685,3.28,.078,.69,'ce9260')
 B(.56,.71,-2.76,.65,.71,3.58,'ae7c56')
 B(.56,1.10,-2.76,.73,.078,3.71,'e5bc86')
 B(1.98,1.18,-.69,.43,.065,.29,navy)
 B(1.98,1.33,-.69,.086,.31,.08,navy)
 B(1.98,1.52,-.69,.61,.391,.077,'253847')
 B(.58,1.18,-3.7,.29,.065,.43,navy)
 B(.58,1.33,-3.7,.08,.31,.086,navy)
 B(.58,1.52,-3.7,.077,.391,.61,'253847')
 for u in [1.2,2.67]:B(u,1.158,-.66,.4,.055,.33,white)
 for v in [-2.71,-4.21]:B(.48,1.158,v,.35,.055,.35,white)
 B(2.9,1.56,-5.70,2.58,2.37,.44,'68909b')
 for j in range(3):
  B(2.05+j*.85,1.56,-5.45,.81,2.24,.047,'bbd1d0')
  B(2.32+j*.85,1.6,-5.41,.041,.22,.057,frame)
 for u in [1.61,4.25]:B(u,3.065,-3.0,.25,.08,2.15,'fffddd')
 B(4.97,2.18,-5.951,1.07,1.13,.065,blue)
 for j in range(6):B(4.97,2.35-.11*j,-5.89,.75,.027,.027,cream)
 # Blue wraparound fascia and pale metal trim.
 B(2.9,3.24,-3.1,6.18,.24,6.58,ivory)
 B(2.9,3.68,-3.1,6.52,.83,6.86,blue)
 for Y in [3.31,4.077]:B(2.9,Y,-3.1,6.57,.066,6.93,'e8f4f5')
 B(2.9,4.157,-3.1,6.50,.098,6.85,blue)
 S(2.92,3.694,.369,'新郑市实验高中  保安室',.45)
 S(-.391,3.694,-2.98,name+'   保 安 室',.57,white,-90)
 for Y in [3.556,3.689,3.822]:
  for v in [-5.89,-.154]:B(-.369,Y,v,.037,.04,.8,'79cce2')
 for u in [.33,5.54]:
  pipe((x+u,3.69,z+.34),(x+u,3.69,z+.395),.269,'f2c35b',N=6)
  pipe((x+u,3.69,z+.396),(x+u,3.69,z+.419),.212,'104382',N=6)
  S(u,3.7,.437,'★',.272,'ffe089')
 # Green canopy over the service windows.
 B(-.48,2.85,-2.48,1.27,.114,5.78,aqua)
 B(2.66,2.85,.45,6.76,.11,1.08,aqua)
 for j in range(9):
  B(-.48,2.92,-5.31+j*.689,1.27,.04,.045,'78c6be')
  B(-.44+j*.79,2.92,.45,.04,.04,1.10,'78c6be')
 B(-1.088,2.80,-2.48,.08,.147,5.78,frame)
 B(2.66,2.80,.974,6.76,.147,.072,frame)
 for v in [-4.76,-.655]:pipe((x,2.39,z+v),(x-1.06,2.812,z+v),.033,frame)
 B(-.081,1.74,-.32,.092,1.46,.45,blue)
 for j,ch in enumerate('来访登记'):S(-.146,2.201-j*.303,-.32,ch,.237,white,-90)
 B(2.24,.617,.05,2.2,.401,.068,wine)
 S(2.24,.617,.103,'来 访 请 登 记',.26,cream)
 B(-.056,1.82,-5.476,.105,1.13,1.18,blue)
 B(-.127,1.71,-5.476,.05,.84,1.10,white)
 S(-.16,2.244,-5.476,'公 示 栏',.185,white,-90)
 for j in range(5):B(-.173,1.99-.125*j,-5.476,.022,.026,.84,navy)
 
def small_booth():
 # The square guard booth sits between the west wall return and the left jamb.
 x=36.33;z=63.83
 def B(u,y,v,w,h,d,c):box(x+u,y,z+v,w,h,d,c)
 frame='25485b';blue='205388';trim='e6eddf';ivory='e8dcc4'
 hit(x+1.52,1.565,z-1.5,3.04,3.13,3)
 plan.append([x+1.52,z-1.5,3.04,3])
 B(1.52,.121,-1.5,3.13,.24,3.09,frame)
 B(1.52,.526,-1.5,3.04,.57,3,ivory)
 B(1.52,.824,-1.5,3.11,.078,3.07,trim)
 B(1.52,1.72,-2.92,3.04,1.82,.16,ivory)
 B(2.96,1.72,-1.5,.16,1.82,3,ivory)
 for a in [0,2.82]:
  B(.09,1.686,-.09-a,.18,1.74,.18,frame)
  B(.04,1.69,-.09-a,.103,1.74,.071,trim)
 B(1.78,1.68,-.09,.15,1.72,.18,frame)
 for Y in [.89,2.124,2.49]:
  B(.06,Y,-1.5,.093,.066,2.68,frame)
  B(.93,Y,-.06,1.57,.066,.097,frame)
 for v in [-.61,-1.51,-2.386]:B(.06,1.69,v,.088,1.59,.055,frame)
 B(.92,1.69,-.06,.051,1.59,.094,frame)
 B(-.11,.91,-1.5,.41,.088,2.71,trim)
 B(2.38,1.38,-.035,1.01,2.31,.131,frame)
 B(2.38,1.67,.035,.86,1.49,.056,'497787')
 B(2.77,1.22,.087,.045,.32,.068,trim)
 B(.55,.875,-1.48,.69,.74,2.46,'a67e5c')
 B(.55,1.251,-1.48,.73,.068,2.5,'ecc08b')
 B(.59,1.336,-2.08,.33,.1,.53,frame)
 B(.59,1.57,-2.08,.085,.4,.63,'273849')
 B(.49,1.299,-1.2,.37,.027,.47,white)
 B(1.79,1.28,-1.69,.64,.85,.69,navy)
 B(1.79,1.68,-2.801,1.13,.92,.056,blue)
 for j in range(5):B(1.79,1.936-.106*j,-2.76,.872,.037,.045,cream)
 B(1.52,2.59,-1.5,3.23,.2,3.21,ivory)
 B(1.454,2.843,-1.5,3.59,.395,3.39,blue)
 for y in [2.661,3.044]:B(1.45,y,-1.5,3.62,.045,3.43,trim)
 B(1.482,3.102,-1.5,3.42,.087,3.31,frame)
 sign(x-.383,2.857,z-1.5,'保 安 室',.264,white,-90)

def east_wall():
 # Looking towards Duxing, the booth is left of the lane and the wall is on the right.
 x=37.6
 start,end=69.37,115.99
 for y,h,w,c in [(.257,.51,.49,'545762'),(1.38,1.83,.34,'e6c9ac'),(2.28,.15,.475,'b8644d'),(2.39,.12,.57,cream)]:
  box(x,y,(start+end)/2,w,h,end-start,c)
  box(35.105,y,61.38,2.49,h,w,c)
 hit(x,4.0,(start+end)/2,.56,8.0,end-start)
 hit(35.105,4.0,61.38,2.6,8.0,.56)
 # 防止踩保安室/门禁箱翻越二门围墙
 hit(35.4,5.4,62.3,3.8,5.2,3.6)
 step=(end-start-.36)/11
 for j in range(12):
  Z=start+.18+step*j
  box(x,1.263,Z,.632,2.53,.55,'ba6651',True)
  box(x,2.58,Z,.755,.15,.696,cream)
  box(x,.285,Z,.681,.57,.65,'585563')
  if j!=11:
   for s in [-1,1]:
    box(x+s*.193,1.39,Z+step/2,.048,1.49,step-.71,'cca48a')
    box(x+s*.221,1.39,Z+step/2,.044,1.36,step-.83,'f3e2c5')
 small_booth()
 pad(37.38,66.525,6.48,5.62,'cbb7a5',.046)
 for s in [-1,1]:
  pad(37.28,66.525+s*2.694,6.34,.125,'a4917f',.052)
  box(x+s*.09,.047,66.525,.048,.045,5.22,'808c90')
 box(x,.702,63.96,.245,1.404,.21,'415463',True)
 for Y in [.53,.65,1.22]:box(x,Y,63.96,.254,.07,.22,'ffc458')
 box(x,.73,69.19,.43,1.46,.402,navy,True)
 box(x,1.47,69.19,.464,.06,.45,'bdced0')
 for Y in [.26,.42,1.3]:box(x,Y,69.19,.45,.072,.418,'ffb346')
# A walkable L-shaped site matching the registration map.
pad(0,0,1600,1600,'9fb884',-.1)
pad(-6,0,266,256,'d8c9ae',0)
pad(-168,-43,70,170,'89ac63',0)
hit(0,-.443,0,600,1,600)
for x,z,w,d in [(126,0,1,260),(-202,-43,1,171),(-169,42,66,1),(-136,86,1,88),(-71.24,-127,263.52,1),(115.24,-127,23.52,1),(-79,116,114,1),(31.45,116,12.3,1),(89.5,116,73,1)]:
 box(x,1.15,z,w,2.3,d,'deb097',True);box(x,2.35,z,w+.18,.14,d+.18,cream)
 hit(x,5.2,z,w,5.8,d)
hit(0,4.0,128,350,8.0,1.2)
pad(0,122,272,12,'b2b0a8',.01)
for x in range(-125,126,3):
 pad(x,122,.018,12,'938f88',.016)
for z in range(118,129,2):pad(0,z,267,.023,'857d78',.017)
for x,z,w,d in [(-91,12.5,58,8),(14,13,152,10),(86,20,8,15),(104,24.5,36,6),(0,41,244,9),(0,-14,242,8),(0,-66,244,7),(-56,-96,108,6),(60,-43,9,168),(-63,-27.5,8,190),(-105,-46,8,124)]:
 pad(x,z,w,d,'f8e4be',.012);pad(x,z,w-.36,d-.36,'83878b',.014)
for s in [-1,1]:pad(0,13+s*.185,108,.135,'ffd577',.023)
for z in range(-115,113,7):
 for x in [60,-63]:
  if (x<0 and z<65) or z<40:pad(x,z,.13,3,'ffdc80',.019)
# Gate, globe sculptures and entrance plaza
pad(0,91,89,50,'d4c9ba',.023)
for i in range(-11,12):
 pad(i*3,91,.032,50,'b8ae9d',.025)
for i in range(14):pad(0,68+i*3,89,.034,'b8ae9d',.026)
building(-23,112,7,7,1,'','b06b51')
guard_room(19.5,116.18,'南门')
box(13.964,.702,114.64,.21,1.404,.245,'415463',True)
for Y in [.53,.65,1.22]:box(13.964,Y,114.64,.22,.07,.254,'ffc458')
box(19.19,.73,114.64,.402,1.46,.43,navy,True)
box(19.19,1.47,114.64,.45,.06,.464,'bdced0')
for Y in [.26,.42,1.3]:box(19.19,Y,114.64,.418,.072,.45,'ffb346')
for Z in [114.55,114.73]:box(16.55,.047,Z,5.22,.045,.048,'808c90')
for x in (-12,12):
 box(x,1.68,115,3.68,3.36,3.5,'835644',True)
 for i in range(3):box(x,3.39+i*.2,115,3.8-.55*i,.2,3.58-.5*i,'96654c')
 for j in range(3):
  a=j*tau/3
  pipe((x+.41*cos(a),3.9,115+.41*sin(a)),(x+1.75*cos(a),6.08,115+1.75*sin(a)),.247,cream,.16,6)
 orb(x,6.74,115,1.64,1.64,1.64,'2195d7',32,18,earth=True)
 box(x,1.97,116.78,1.66,.92,.09,'623e30')
 sign(x,1.98,116.84,'求 真' if x<0 else '笃 行',.45,gold,0,1)
 for j in range(10):box(x*.76+j*.19*(1 if x<0 else -1),1.04,115,.055,2,.055,navy)
box(0,1.43,115,15,2.86,1.41,'815846',True)
box(0,.23,115,22,.46,1.77,'94664e',True)
box(0,2.85,115,15.1,.12,1.52,'af8461')
for s in [-1,1]:
 for i in range(2):
  x=s*(19.85+i*4.32)+(8.11 if s>0 else 0)
  box(x,.15,116.57,3.93,.30,1.85,'987d69',True)
  hedge(x,116.61,3.76,1.61)
 for j in range(7):
  x=s*(13.96+j*.77)
  pad(x,116.52,.49,2.84,'eae2c8',.026)
 for z in (78,89,100):
  for x in [29,30,31]:
   pad(s*x,z,.68,.068,cream,.035)
for j,char in enumerate('新郑市实验高中'):
 sign((j-3)*1.82,1.65,115.73,char,1.5,'4e3024',0,1)
 sign((j-3)*1.82-.035,1.69,115.76,char,1.50,'ffda87',0,1)
box(0,.26,116.73,16.2,.48,1.7,'cd9e77',True)
pad(0,116.73,15.86,1.39,'76a54d',.51)
for i in range(80):
 orb(rand(-7.8,7.8),.56,rand(116.12,117.28),.104,.13,.11,pick(['f2a54e','ec624b','fcd670','789d37']),5,3)
for s in (-1,1):
 for i in range(8):
  x=s*(9.2+i*2.8)
  pad(x,73,.09,5.3,white,.036);pad(x+s*1.4,70.35,2.8,.09,white,.036)
 for i in range(3):
  x=s*(11+i*6)
  box(x,.59,73,1.94,.87,4.14,pick(['f3e7d0','597784','538da3','f8f8ec']),True)
  box(x,1.23,73,1.8,.59,2.42,'324962')
  box(x,1.55,73,1.86,.1,2.5,'e7ebe9')
  for a in [-1,1]:
   box(x+a*.59,.67,75.09,.46,.19,.05,'fff5c6')
   for b in [-1,1]:pipe((x+a*.86,.39,73+b*1.34),(x+a*1.02,.39,73+b*1.34),.365,'283140')
 x=s*13
 pole(x,0,84,.49,1.23,'a98c75');hit(x,4,84,1.5,8,1.5)
 for i in range(8):
  a=i*tau/8;pole(x+.67*cos(a),.49,84+.67*sin(a),9,.082,'e0af5f')
 for i in range(8):pole(x,.53+i*1.21,84,.112,.82,'ffd37e')
 for i in range(3):lamp(s*34,79+i*14);bench(35.35 if s>0 else -37,83+i*12)
 if s<0:
  pad(-41,98,9,31,'80ae5d',.031);hedge(-37.6,99,1.25,30)

# Keep procedural variation in the rest of campus independent of this local addition.
rng_before_wall=R.getstate()
east_wall()
for z in [72.47,77.06]:
 pad(35.45,z,1.78,1.78,'e7dbbe',.052)
 pad(35.45,z,1.53,1.53,'63594a',.058)
 for k in range(13):
  pad(34.755+k*.116,z,.047,1.49,'505d5e',.064)
  pad(35.45,z-.695+k*.116,1.49,.047,'727c76',.068)
 oval(35.45,.075,z,.36,.36,'705341')
R.setstate(rng_before_wall)
# Office: keep the upper storeys and open the ground floor.
plan.append([0,58,36,15])
box(0,10.3,58,36,12.4,15,'bf675d',True)
for s in [-1,1]:box(s*11.7,2.05,58,12.6,4.1,15,'bf675d',True)
for s in [-1,1]:
 depth=11.04 if s>0 else 12.5
 # West wing runs from the lobby block to the iron fence at X=-48.
 width=29.94 if s<0 else 16
 building(s*(18+width/2),50.25+depth/2,width,depth,3,'','bf6c5c',4.02)
 sign(s*26,14.04,50.2+depth,'今 日 送 来 学 子' if s<0 else '明 天 还 您 栋 梁',1.66,wine)
 for i in range(3):pole(s*(20+i*6),12.4,50.06+depth,2.39,.045,navy)
 for j in range(3):
  window(s*12.2,6.35+j*3.88,65.53,8.64,2.12,1,7)
  box(s*12.2,5.17+j*3.88,65.68,9,.17,.37,cream)
 for i in range(7):flag(s*(8.4+i*1.48),16.94,65)
 box(s*12.4,2.27,65.73,8.86,3.61,.4,cream)
 for a in (-1,1):
  panel(s*12.4+a*2.1,2.31,65.95,3.84,2.98,wine)
  for j in range(3):panel(s*12.4+a*2.1,2.05-j*.42,66,2.87,.13,cream)
  sign(s*12.4+a*2.1,3,66.05,'立 德 树 人' if s<0 else '求 真 务 实',.55,gold)
 for i in [3.4,4.5,6.88]:
  pole(s*i,4.6,66.2,11.55,.21,cream)
  for y in [4.7,16.14]:pole(s*i,y,66.2,.25,.36,white)
 arch(s*5.68,5.13,65.95,1.66,9.03)
 for j in [7.4,3.52]:
  pole(s*j,.5,68.09,3.89,.235,cream)
  pole(s*j,.48,68.09,.35,.44,white)
  hit(s*j,2.26,68.09,.5,4.08,.5)
box(0,16.65,58,36.69,.36,15.58,cream)
box(0,16.98,58,36.19,.39,15.25,'985a55')
box(0,10.51,65.66,14.62,13.1,.5,'ac5148')
arch(0,5.06,66.01,4.95,8.1)
for i in range(30):
 a=i*pi/30;b=(i+1)*pi/30
 A=(5.74*cos(a),16.9+2.34*sin(a),65.96);B=(5.74*cos(b),16.9+2.34*sin(b),65.96)
 face([(0,16.9,65.96),A,B],brick2);pipe(A,B,.102,cream,N=5)
pipe((0,16.95,66),(0,16.95,66.4),.98,cream,N=28)
pipe((0,16.95,66.4),(0,16.95,66.46),.82,'22577b',N=28)
sign(0,16.95,66.5,'实',1.13,white,0,1)
box(0,4.37,67,16.1,.42,3.8,cream)
face([(-8,4.53,68.91),(8,4.53,68.91),(0,5.72,68.91)],brick2)
for s in [-1,1]:pipe((s*8,4.52,68.93),(0,5.72,68.93),.12,cream)
# 02: school office. A continuous raised tiled lobby between the two flights.
def office_passage():
 floor=.69
 box(0,.36,57.95,10.84,.66,20.72,'dec9af',True)
 for k in range(-4,5):pad(k*1.125,57.95,.021,20.7,'ae977f',.697)
 for k in range(19):pad(0,48.03+1.11*k,10.74,.018,'ae977f',.698)
 for s in [-1,1]:
  start=47.59 if s<0 else 68.31
  stairs.append([0,10.82,start+s*1.95,start,.055,floor])
  for k in range(5):
   y=.055+(5-k)*.127
   box(0,y/2,start+s*(k+.5)*.39,10.86,y,.39,'95584b')
   box(0,y,start+s*(k+.89)*.39,10.86,.024,.072,'efc886')
  for t in [-1,1]:
   box(t*5.63,.44,start+s*.52,.47,.88,2.99,'a05241',True)
   box(t*5.63,.921,start+s*.52,.49,.082,3.04,cream)
  box(s*5.46,2.29,58,.21,3.66,15.3,'f7e3c9')
  box(s*5.34,1.04,58,.09,.74,15.24,'864f3f')
  box(s*5.32,1.443,58,.11,.094,15.24,'cc9f68')
  pad(s*4.93,57.95,.16,20.74,'854836',.701)
  for z in [52.25,55.13,58,60.87,63.75]:
   box(s*5.27,2.63,z,.16,1.82,2.09,'8a5440')
   box(s*5.17,2.63,z,.065,1.69,1.97,'fff1cd')
   box(s*5.12,3.247,z,.036,.19,1.72,'b53929')
   for i in range(6):box(s*5.12,2.99-i*.179,z,.039,.042,1.33 if i==5 else 1.7,'916c53')
  for z in [50.49,54,58,62,65.4]:
   box(s*5.07,2.4,z,.45,3.47,.41,cream,True)
   box(s*5.07,1.04,z,.48,.71,.44,'994f36')
  for z in [50.32,65.48]:
   # Glazed sidelights and transom leave the middle clear.
   for i in range(3):
    x=s*(2.73+i*.84)
    box(x,2.2,z,.835,3.04,.105,'375869',True)
    box(x-.411,2.2,z,.056,3.06,.166,'d9c7ad')
   box(s*3.58,3.32,z,2.59,.063,.17,cream)
  for j in [0,1,2]:
   y=6.14+3.91*j
   for X in [7.31,14.45]:window(s*X,y,50.49,1.94,2.22,-1,2)
  box(s*17.31,8.36,50.3,.116,16.06,.13,'854e43')
  pole(s*4.1,.69,47.66,3.55,.242,cream,18)
  hit(s*4.1,2.47,47.66,.51,3.55,.51)
  for j in range(2):
   pole(s*4.1,.69+3.29*j,47.66,.235,.34,white,16)
  # Short garden beds beside the rear stairs.
  box(s*6.69,.259,48.12,1.38,.49,3.46,'925244',True)
  hedge(s*6.69,48.12,1.22,3.22)
 for z in [50.32,65.48]:
  box(0,3.86,z,10.77,.45,.137,'354554')
  for j in range(-5,6):box(j*.934,3.86,z,.045,.446,.169,cream)
 for z in [51.35,54.41,57.47,60.53,63.59]:
  box(0,4.017,z,10.7,.141,.31,'dbc4a5')
  for x in [-2.8,0,2.8]:box(x,3.936,z,1.41,.067,.254,'fffde7')
 for j in range(3):window(0,6.13+3.91*j,50.495,6.3,2.2,-1,7)
 box(0,4.37,48.64,13.87,.54,4.26,'9f5944')
 box(0,4.09,48.66,13.98,.13,4.3,cream)
 box(0,4.44,46.48,13.79,.87,.19,'af2c2a')
 sign(0,4.444,46.356,'视 质 量 如 生 命　 把 教 育 当 事 业',.623,'ffe5a1',180)
 face([(-6.84,4.87,46.58),(6.84,4.87,46.58),(0,6.01,46.58)],'a96953')
 for s in [-1,1]:
  pipe((s*6.87,4.86,46.48),(0,6.01,46.48),.103,cream)
  for j in range(3):orb(s*(.48+.36*j),5.21,46.47,.29,.226-j*.05,.072,cream)
  for x in [1.34,3.99]:pole(s*x,4.68,47,2.44,.05,'5e5149')
  sign(s*11,18.19,50.29,'好 好 学 习' if s>0 else '天 天 向 上',1.78,wine,180,1)
  for j in range(5):pole(s*(6.6+2.22*j),17,50.63,1.797,.034,'745446')
  box(s*11,17.68,50.614,9.67,.061,.065,'745446')
 orb(0,5.43,46.455,.24,.26,.074,white)
 sign(0,6.81,46.83,'高 考 必 胜',1.79,'ba2720',180)
 sign(0,6.79,46.866,'高 考 必 胜',1.79,'f5c18f',180)
 box(0,4.4,68.962,5.08,.71,.124,'9f3e31')
 sign(0,4.407,69.055,'求 真 楼',.56,'ffe9ac')
 # Solid lines on the road and the open ground-level colonnade opposite.
 for s in [-1,1]:
  pad(0,41+s*.189,109,.147,'ffcd47',.042)
  pad(0,41+s*4.21,109,.125,'fff9e5',.039)
  for k in range(4):
   X=s*(6.18+1.02*k)
   pole(X,.09,34.4,2.38,.032,'a7acaf')
   face([(X,2.35,34.4),(X+.76,2.16,34.42),(X+.78,1.67,34.39),(X,1.85,34.4)],'ce3732')
  # Keep the approach to the west flight beside the through hall clear.
  for x in [13.6 if s<0 else 9.62,16.7,24.6,38.62]:
   box(s*x,.72,34.3,1.94,1.34,.126,'814636')
   box(s*x,.79,34.4,1.87,1.14,.106,red)
   sign(s*x,.8,34.478,'严 谨 求 实',.31,'ffe6aa')
  shelter(s)

def shelter(s):
 # Seen from Lanyue, the left-hand bay is to the east, at positive X.
 X=21.03*s
 box(X,3.08,48.38,21.14,.108,4.04,'268e81')
 box(X,3.082,46.34,21.23,.153,.098,'eef3da')
 for j in range(17):box(s*(10.55+j*1.31),3.153,48.4,.065,.068,4.09,'89d1c4')
 for j in range(6):
  x=s*(10.57+4.19*j)
  if s<0 and j==1:x=-15.57  # Align post with booth divider, clear the central approach.
  pole(x,0,46.59,3.04,.072,'326c63')
  pipe((x,2.38,46.59),(x,3,47.36),.052,cream)
  box(x,2.988,48.39,.123,.098,4.02,'bfded2')
 if s>0:
  box(X,1.49,50.061,21.13,2.952,.386,'1c564a',True)
  box(X,2.73,49.84,21.11,.079,.085,'89d1c4')
  box(X,.823,49.661,20.91,.086,.572,'bdd1c0')
  hit(X,.942,49.627,20.88,1.88,.657)
  for j in range(13):public_phone(11.9+j*1.52,49.816)
 else:
  phone_booths(-14.76,49.79)
  for j in range(3,7):
   x=s*(12+2.76*j)
   for z in [47.81,49.07]:pipe((x-.09,.32,z),(x+.09,.32,z),.31,navy)
   box(x,.68,48.44,.49,.51,1.31,pick([white,'9fc1c8',red]))
   box(x,.99,48.62,.49,.13,.89,navy)
   pole(x,.54,47.77,.74,.052,navy)
   box(x,1.29,47.77,.69,.064,.054,navy)
   hit(x,.58,48.42,.62,1.12,1.92)

def public_phone(x,z,box=box,pipe=pipe):
 # Raised fascia, LCD, keypad, green handset and a loop of armoured cord.
 def B(dx,y,dz,w,h,d,c):box(x+dx,y,z+dz,w,h,d,c)
 B(0,1.639,-.102,.736,1.044,.228,'08764e')
 B(0,1.633,-.228,.66,.96,.065,'2abb73')
 B(0,2.142,-.208,.797,.111,.433,'00a469')
 B(-.102,1.858,-.27,.327,.177,.026,'142832')
 B(-.103,1.863,-.293,.275,.119,.026,'bbeb9c')
 B(-.102,1.47,-.27,.349,.464,.034,'135341')
 for r in range(4):
  for k in range(3):B(-.208+.104*k,1.623-.102*r,-.305,.078,.073,.046,'f3e8bf' if r<3 else 'ffae45')
 B(.208,1.633,-.29,.153,.77,.069,'064a35')
 B(.207,1.63,-.399,.092,.54,.098,'123b34')
 for y in [1.346,1.913]:
  pipe((x+.206,y,z-.315),(x+.206,y,z-.466),.102,'154738',N=10)
 for n in range(14):
  def cord(i):
   t=i/14
   return (x+.213-.37*t,1.311-.206*t-.278*sin(t*pi),z-.422-.088*sin(t*pi))
  pipe(cord(n),cord(n+1),.015,'263738',N=5)

def phone_booths(bank,z,count=5,spacing=1.62,west=False):
 # Rotate the same booth components and their colliders onto a west-facing wall.
 B,P,H,D=box,pipe,hit,pad
 if west:
  def B(x,y,u,w,h,d,c,solid=False):box(u,y,2*bank-x,d,h,w,c,solid)
  def H(x,y,u,w,h,d):hit(u,y,2*bank-x,d,h,w)
  def D(x,u,w,d,c,y):pad(u,2*bank-x,d,w,c,y)
  def P(a,b,*args,**kwargs):
   def pt(v):return (v[2],v[1],2*bank-v[0])
   pipe(pt(a),pt(b),*args,**kwargs)
 span=count*spacing
 B(bank,1.48,z+.165,span+.14,2.94,.29,'165947',True)
 B(bank,2.72,z-.69,span+.24,.137,1.91,'19745e')
 B(bank,2.673,z-1.627,span+.27,.205,.115,'09745d')
 B(bank,2.78,z-1.634,span+.32,.052,.142,'cff0df')
 for i in range(count*2+1):
  B(bank+(i-count)*(span-.13)/(2*count),2.803,z-.69,.05,.05,1.83,'388f77')
 B(bank,.844,z-.24,span+.06,.094,.598,'d3e2d4')
 H(bank,.925,z-.183,span+.07,1.85,.727)
 for j in range(count):
  x=bank+(j-(count-1)/2)*spacing
  public_phone(x,z,B,P)
  B(x,2.644,z-.755,.88,.046,.17,'fffee0')
  D(x,z-.905,spacing-.094,1.13,'c2cec4',.055)
 for j in (0,count):
  x=bank+(j-count/2)*spacing
  B(x,1.35,z-.725,.079,2.60,1.58,'287763',True)
  for side in (-1,1):
   B(x+side*.044,1.71,z-.755,.019,1.29,1.39,'9ed0cf')
  B(x,1.336,z-1.53,.097,2.55,.096,'daf1da')
  B(x,.565,z-.745,.112,.084,1.56,'6baf99')

office_passage()

rooms=[]
panes=[]
def glazed_wall(x,z,y,along_x,normal,length,bays,outer=True,privacy=False,facade='cf7867',opening=None):
 # Local a runs along the wall. Positive b points away from the room.
 def bounds(a,b,h,w,d,t):
  if along_x:return (x+a,y+h,z+b*normal,w,t,d)
  return (x+b*normal,y+h,z+a,d,t,w)
 def part(a,b,h,w,d,t,c):
  box(*bounds(a,b,h,w,d,t),c)
 def masonry(a,h,w,t):
  part(a,0,h,w,.2,t,facade if outer else 'f2e8d5')
  if outer:part(a,-.107,h,w,.017,t,'f2e8d5')
 # Glass and frame stop movement and the follow camera. Only draw masonry outside the openings.
 hit(*bounds(0,0,1.68,length,.2,3.36))
 # One sill line on both faces: the bottom third of a 3.36 m wall is solid.
 lo,hi=3.36/3,2.70
 mid=(hi+lo)/2; height=hi-lo; pitch=length/bays
 pier=.56 if outer else .64
 if opening: pier=pitch-opening
 width=pitch-pier
 frame='40596c'
 masonry(0,lo/2,length,lo)
 masonry(0,(3.36+hi)/2,length,3.36-hi)
 for k in range(bays+1):
  a=k*pitch-length/2
  if k==0 or k==bays:masonry(a+(pier/4 if not k else -pier/4),mid,pier/2,height)
  else:masonry(a,mid,pier,height)
 for k in range(bays):
  a=(k+.5)*pitch-length/2
  if privacy:part(a,0,mid,width,.034,height,'80afbb')
  else:panes.append(bounds(a,0,mid,width,.018,height))
  for side in (-1,1):
   part(a+side*(width/2-.038),0,mid,.076,.164,height,frame)
   part(a,0,mid+side*(height/2-.037),width,.165,.074,frame)
  part(a,0,hi-.51,width,.096,.054,frame)
  bars=max(2,round(width/.96))
  for n in range(1,bars):part(a-width/2+width*n/bars,0,mid,.052,.093,height,frame)
  part(a,0,lo-.029,width+.15,.35,.065,frame)
  part(a,-.105,lo-.102,width+.08,.084,.075,'beaf9e')

def switchback_stair(x,z,width,depth,east=False,*,north=False,west=False,enclosed=False,mirror=False,floors=5,sign_over_flight=False,open_end=False):
 assert sum((east,north,west))<=1
 along_x=east or west
 direction=-1 if (north or west) else 1
 height=3.6*floors
 # Local a spans the opening, b points in. The second flight returns to the gallery.
 def across(a):return width-a if mirror else a
 def pt(a,b,h):return (x+direction*b,h,z+a) if along_x else (x+across(a),h,z+direction*b)
 def slab(a,b,h,w,d,t,c,solid=False):
  box(*pt(a,b,h),d if along_x else w,t,w if along_x else d,c,solid)
 def rail(a,b,h,aa,bb,hh,r,c):
  pipe(pt(a,b,h),pt(aa,bb,hh),r,c)
 mid=width/2
 front=.28 if open_end else 1.68
 back=depth-(1.64 if open_end else 2.05)
 run=back-front
 wall='f2e8d5';teal='326577';trim='364e5e';oak='aa663d';metal='718991'
 heading=-90*direction if along_x else (0 if north else 180)
 # Terminate the sides, roof and landings inside the rear wall, clear of its outer face.
 rear=depth-.1
 if open_end:
  # Flush with the corridor. Leave both flights visible, with an open rail at the void.
  slab(mid,rear,height/2,width,.2,height,'ce7565',True)
  slab(mid,rear-.11,height/2,width,.025,height,wall)
  rail(mid,front,.98,width-.10,front,.98,.046,oak)
  for a in (mid+.04,width-.1):rail(a,front,.06,a,front,.98,.043,trim)
  hit(*pt(mid*1.5,front,.51),.09 if along_x else mid,.94,mid if along_x else .09)
 else:
  for a in (.078,width-.078):
   slab(a,rear/2,height/2,.156,rear,height,wall,True)
  if enclosed:
   # Interior stairwells have solid rear walls, with a stone dado on the dining side.
   slab(mid,rear,height/2,width,.2,height,wall,True)
   slab(mid,front/2,height-.16,width,front,.28,wall,True)
  else:
   slab(mid,rear,.93,width,.2,1.86,'cf7867',True)
   slab(mid,rear,height-.87,width,.2,1.74,'cf7867',True)
  slab(mid,(front+rear)/2,height-.16,width,rear-front,.28,wall,True)
  # No passage beneath the first return flight. Keep the landing clear.
  slab(mid*1.5,(front+back)/2,.89,mid,run,1.78,wall,True)
  slab(mid*1.5,front+.08,1.66,mid,.16,3.32,wall,True)
  slab(mid*1.5,front-.014,1.66,mid-.46,.04,.93,teal)
  sign(*pt(mid*1.5,front-.044,1.66),'注 意 脚 下',.28,white,heading)
 # Keep the narrow well between the two rails impassable.
 hit(*pt(mid,(front+back)/2,height/2),run if along_x else .1,height,.1 if along_x else run)
 for j in range(floors):
  y=.06+3.6*j
  X,_,Z=pt(0 if mirror else width,depth,0)
  rooms.append([min(x,X),min(z,Z),max(x,X),max(z,Z),j,'楼梯间',[]])
  slab(mid,front/2,y-.126,width,front,.252,'e1ddd4' if enclosed else 'dfd6c5',True)
  if open_end:
   slab(mid,rear-.16,y+2.88,1.52,.45,.05,teal)
   sign(*pt(mid,rear-.20,y+2.88),str(j+1)+' F',.28,white,heading)
  else:
   if enclosed:
    for h,tone,thickness in ((.435,'acc1bf',.87),(.065,'596b72',.13),(.88,'738f94',.036)):
     for a in (-.012,width+.012):slab(a,depth/2,y+h,.035 if h==.435 else .048,depth,thickness,tone)
     slab(mid,depth+.012,y+h,width,.035 if h==.435 else .048,thickness,tone)
   slab(mid,.12,y+3.042,width,.24,.636,wall,True)
   slab(mid,.018,y+2.734,width,.30,.087,trim)
   label_x=mid*.5 if sign_over_flight and j==0 else mid
   slab(label_x,-.046,y+3.02,2.71,.11,.467,teal)
   sign(*pt(label_x,-.114,y+3.02),'楼 梯    /    '+str(j+1)+' F',.298,white,heading)
   slab(mid,.97,y+3.245,1.82,.183,.095,'fff8d0')
   for a in (.17,width-.17):
    slab(a,.102,y+1.36,.132,.283,2.72,trim,True)
    slab(a,front/2,y+.437,.055,front,.874,'a2c1be')
  for a in (mid*.5,mid*1.5):
   slab(a,front-.185,y+.008,mid-.37,.17,.016,'d7a059')
  if j==floors-1:
   # Guard the void where there is no next flight.
   if open_end:
    hit(*pt(mid*.5,front-.06,y+.44),.12 if along_x else mid,.88,mid if along_x else .12)
    for a in (.12,mid-.05):rail(a,front-.06,y,a,front-.06,y+.94,.042,trim)
   else:slab(mid*.5,front-.06,y+.44,mid,.12,.88,teal,True)
   rail(.15,front-.06,y+.94,mid,front-.06,y+.94,.064,oak)
   break
  if not enclosed:
   gx,_,gz=pt(mid,rear,0)
   glazed_wall(gx,gz,y+1.80,not along_x,direction,width,2)
   slab(mid,rear,y+5.28,width,.2,.24,'cf7867',True)
  slab(mid,(back+rear)/2,y+1.674,width,rear-back,.252,'e1ddd4' if enclosed else 'e6d7bf',True)
  slab(mid,depth-.233,y+2.18,width-.32,.061,.76,'a2c1be')
  slab(mid,back+.86,y+5.045,1.79,.22,.077,'fff9db')
  for k in (0,1):
   a=mid*(k+.5)
   start,end=(front,back) if k==0 else (back,front)
   bottom=y+1.8*k
   # Last field selects X instead of Z as the axis of travel.
   stairs.append([(z if along_x else x)+across(a),mid,(x if along_x else z)+direction*start,(x if along_x else z)+direction*end,bottom,bottom+1.8,along_x])
   step=(end-start)/12
   hand=mid+(.079 if k else -.079)
   side=width-.242 if k else .242
   for n in range(12):
    b=start+step*(n+.5)
    h=bottom+.15*(n+1)
    slab(a,b,h-.166,mid-.032,abs(step)+.004,.331,'c5c3be' if enclosed else 'b9ac9d')
    slab(a,b,h-.012,mid-.04,abs(step),.024,'e1ddd4' if enclosed else 'eee3cc')
    slab(a,b-step*.38,h+.002,mid-.12,.041,.009,'665853')
    rail(hand,b,h-.035,hand,b,h+.898,.028,metal)
    if n%4==0:rail(side,b,h+.83,width-.15 if k else .15,b,h+.83,.03,metal)
   rail(hand,start,bottom+.945,hand,end,bottom+2.745,.055,oak)
   rail(hand,start,bottom+.47,hand,end,bottom+2.27,.029,metal)
   rail(side,start,bottom+.945,side,end,bottom+2.745,.048,oak)
   for b,h in ((start,bottom),(end,bottom+1.8)):
    rail(hand,b,h-.01,hand,b,h+.95,.051,trim)


# Ground-floor through hall under the central plaque.
def through_hall(z):
 box(0,-.055,z,12,.23,10,'e7dcc6',True)
 box(0,3.41,z,12,.19,10,'f6efdb',True)
 for k in range(-5,6):pad(k,z,.015,10,'c8baa6',.064)
 for k in range(-4,5):pad(0,z+k,12,.015,'c8baa6',.064)
 for s in (-1,1):
  # Floor inlays point from the forecourt to the rear exit.
  for x,w,c in [(2.38,.15,'537479'),(2.55,.042,'ae8259'),(5.6,.18,'846954')]:
   pad(s*x,z+.98,w,11.96,c,.069)
  box(s*5.95,1.68,z,.12,3.36,10,'f4e8d5',True)
  box(s*5.87,.55,z,.064,1.07,10,'91b5af')
  box(s*5.82,.145,z,.074,.21,10,'365866')
  box(s*5.83,1.1,z,.092,.06,10,'ab714f')
  for t in (-1,1):
   box(s*5.75,1.67,z+t*4.82,.49,3.34,.43,cream,True)
   box(s*5.75,.24,z+t*4.82,.54,.45,.53,'72554d')
   box(s*5.82,2.05,z+t*2.23,.086,1.39,3.2,'497571')
   box(s*5.75,1.328,z+t*2.23,.2,.07,3.22,'b07253')
   for k in range(4):
    box(s*5.76,2.06,z+t*2.23+(k-1.5)*.728,.044,.91,.586,'fff5d9')
    for n in range(4):
     box(s*5.73,2.32-.143*n,z+t*2.23+(k-1.5)*.728,.022,.027,.428,'b28258' if not n else '82948e')
  box(0,3.19,z+s*4.82,11.6,.26,.46,'ead4b8')
  box(0,3.06,z+s*4.82,11.6,.06,.49,'9e5d4b')
 for v in (-3.6,0,3.6):
  for x in (-3.75,0,3.75):
   box(x,3.263,z+v,1.74,.106,.48,'9eaa9d')
   box(x,3.194,z+v,1.62,.044,.38,'fffed9')

# The three desk finishes share one set of dimensions. Write each mesh once,
# then group its translations by classroom for frustum and distance culling.
desk_batches=[defaultdict(list) for _ in range(6)]
def school_desk(style):
 global model_key
 model_key='desk'+str(style)
 top,edge,steel=[('c59a74','75463d','96a69a'),('dec8a5','806756','a7ada3'),('cfbaa0','426e99','99a9ad')][min(style,2)]
 # The open book shelf and the seat face the writing board at negative X.
 box(0,.77,0,.49,.041,.686,edge)
 box(0,.794,0,.478,.018,.676,top)
 box(-.206,.649,0,.024,.198,.633,steel)
 box(0,.554,0,.425,.032,.633,'758585')
 box(-.015,.274,0,.048,.046,.585,steel)
 for s in (-1,1):
  box(0,.647,s*.308,.421,.192,.026,steel)
  box(0,.312,s*.277,.057,.543,.045,steel)
  box(0,.046,s*.277,.424,.053,.055,steel)
  for t in (-1,1):box(t*.204,.039,s*.277,.065,.072,.064,'424949')
 # Square stool, slightly tucked under the lip of the desk.
 box(.493,.437,0,.315,.039,.35,edge)
 box(.493,.459,0,.305,.014,.34,top)
 for s in (-1,1):
  box(.493,.221,s*.135,.048,.41,.041,steel)
  box(.493,.034,s*.135,.292,.057,.047,'697778')
 box(.493,.183,0,.043,.037,.27,steel)
 # Folded steel channels, side hooks and the rolled lip of the shelf.
 box(.209,.559,0,.021,.039,.623,'647272')
 for side in (-1,1):
  box(-.025,.715,side*.324,.337,.019,.012,'697a7d')
  box(.146,.635,side*.328,.049,.095,.014,'76878c')
  box(.146,.601,side*.351,.039,.018,.052,'566871')
  box(.146,.618,side*.372,.032,.04,.013,'788994')
  box(.49,.132,side*.135,.054,.022,.051,'575e59')
 model_key=None
# Batch the books with the desks so every room can carry senior-class supplies.
for style in range(6):
 school_desk(style)
 if style<3:continue
 model_key='desk'+str(style)
 for i in range(3+style%3):
  box(-.064,.822+.043*i,-.187,.30,.038,.201,'f6edda')
  box(-.064,.842+.043*i,-.187,.31,.007,.211,('436f99','c85742','639777')[(style+i)%3])
 box(.02,.812,.116,.31,.014,.275,'fff9ef')
 for n in range(6):box(-.09+n*.037,.82,.116,.006,.003,.2,'7a9495')
 box(.034,.827,.29,.22,.009,.014,'224270')
 box(-.044,.833,.29,.06,.006,.018,'bbc9cf')
 box(.02,.822,.115,.31,.003,.004,'c4b89e')
 box(-.06,.839+.043*(2+style%3),-.28,.30,.014,.015,'394f62')
 model_key=None

def teacher_station(B,H,L,depth):
 # The speaker faces towards increasing a. Keep the knees clear on the board side.
 c=depth/2
 u=1.47
 def steel(a,b,h,w,d,t,color,solid=False):
  global model_key
  model_key='steel'
  B(u+a,c+b,h,w,d,t,color,solid)
  model_key=None
 steel(0,0,.06,.68,1.57,.12,'677783')
 steel(0,0,.135,.65,1.54,.05,'e3e9ec')
 steel(.252,0,.535,.081,1.52,.81,'b4bfc6')
 for s in (-1,1):
  steel(-.01,s*.725,.545,.598,.091,.81,'c3cdd3')
  steel(.313,s*.718,.558,.055,.072,.812,'e9eef2')
  steel(-.01,s*.819,1.051,.746,.027,.091,'adbcc4')
 steel(0,0,.945,.754,1.66,.065,'6d7b85')
 steel(0,0,1.0,.794,1.71,.068,'e4e9ea')
 steel(.373,0,1.069,.054,1.66,.106,'bfcad3')
 steel(-.03,0,.758,.54,1.405,.031,'9cabaf')
 steel(.302,0,.546,.022,1.284,.601,'d6dde1')
 for k in range(6):steel(.316,0,.326+k*.046,.012,.79,.017,'61717c')
 for s in (-1,1):
  for h in (.305,.791):steel(.318,s*.596,h,.012,.024,.024,'74828a')
 H(u,c,.543,.794,1.71,1.086)
 # Chalk rail under an uninterrupted board at the back.
 width=min(6.32,depth-.95)
 B(L-.185,c,1.89,.106,width,1.64,'a8b2b2',True)
 B(L-.25,c,1.89,.03,width-.132,1.515,'214842')
 B(L-.28,c,1.074,.222,width+.036,.052,'cad2d1')
 B(L-.307,c+1.98,1.135,.091,.192,.07,'ad8055')
 for i in range(3):B(L-.312,c-2.3+.215*i,1.12,.03,.157,.023,('faf7ec','f5d1ae','e2e6b4')[i])

def room_lockers(B,L):
 # Keep every door and pull on the classroom side of the back wall.
 width=8.48
 B(L-.403,5,.433,.51,width,.866,'777f7d',True)
 B(L-.431,5,.89,.59,width+.062,.048,'c6c7ba')
 for k in range(16):
  b=5+(k-7.5)*width/16
  for h in (.238,.646):
   B(L-.673,b,h,.032,width/16-.014,.394,'a4aaa4')
   B(L-.707,b+(.17 if k%2==0 else -.17),h+.02,.039,.029,.103,'55646c')

def staff_workspace(B,L,compact=False):
 # Six desks in two banks, with a wide centre aisle between them.
 for side in ((1,) if compact else (-1,1)):
  a=L-1.54 if compact else L/2+side*1.88
  for row,b in enumerate((2.62,5.13,7.64)):
   B(a,b,.764,2.10,.86,.076,'ac7650',True)
   B(a,b,.805,2.08,.844,.018,'d7ad80')
   B(a,b+.306,.49,1.92,.053,.414,'8a715d')
   B(a+side*.724,b,.376,.534,.75,.737,'8c7463',True)
   B(a-side*.942,b,.37,.056,.754,.716,'72828b')
   for k in range(3):
    B(a+side*.724,b-.39,.176+.222*k,.493,.026,.195,'ceb092')
    B(a+side*.724,b-.41,.192+.222*k,.148,.039,.024,'64656a')
   B(a,b+.115,.848,.363,.231,.036,'323d47')
   B(a,b+.15,1.006,.065,.055,.31,'354454')
   B(a,b+.144,1.225,.74,.062,.44,'24313a')
   B(a,b+.107,1.225,.69,.02,.381,'507484')
   B(a,b-.18,.829,.56,.16,.029,'32404a')
   for i in range(4):
    B(a+side*.753,b,.836+.045*i,.347,.47,.041,['546f79','efe1bd','b26856','f6ecce'][(row+i)%4])
   B(a,b-.914,.486,.592,.56,.112,'354554',True)
   B(a,b-1.166,.78,.583,.11,.614,'344854',True)
   B(a,b-.914,.243,.084,.084,.486,'767f86')
   for t in (0,1):B(a,b-.914,.072,.58 if t else .09,.09 if t else .58,.067,'495763')
 # Tall archive units at the sides and binders in open shelves.
 for s in ((-1,) if compact else (-1,1)):
  a=.415 if s==-1 else L-.415
  B(a,5.55,1.075,.54,4.85,2.15,'797f82',True)
  for k in range(6):
   b=3.55+k*.8
   B(a-s*.28,b,.492,.052,.775,.902,'c7ccc9')
   B(a-s*.321,b+.24,.74,.043,.029,.19,'475662')
   for h in (.97,1.52,2.08):
    B(a-s*.175,b,h,.32,.796,.051,'ccd0cc')
   for i in range(5):
    B(a-s*.203,b-.293+i*.136,1.228,.227,.116,.431,['4f7182','b99969','5b857b','ab6156'][(k+i)%4])
    B(a-s*.321,b-.293+i*.136,1.267,.017,.084,.098,'ece2c7')
   B(a-s*.195,b+.04,1.755,.283,.617,.401,'8da3ae')
 B(L/2,9.48,.435,L-.48,.56,.87,'aab4b4',True)
 B(L/2,9.45,.893,L-.415,.64,.058,'d3bea4')
 B(.189,1.57,1.78,.08,2.23,1.235,'365e5c')
 for i in range(5):B(.237,.839+i*.37,1.78,.029,.297,.655,'fff6dc')



class_lights=[]
def school_class(x,z,j,L,number,kind='教室',orientation=0):
 # Local a follows the teaching axis. b runs from the gallery to the windows.
 y=3.6*j+.06
 mid=L/2
 long=orientation in (-1,1)
 scale=.9 if long else 1.
 def point(a,b,h):
  if long:return (x+orientation*b*scale,y+h,z+a)
  return (x+a,y+h,z+(b if orientation else -b))
 def dims(w,d,t):return (d*scale,t,w) if long else (w,t,d)
 def B(a,b,h,w,d,t,c,solid=False):
  box(*point(a,b,h),*dims(w,d,t),c,solid)
 def H(a,b,h,w,d,t):
  hit(*point(a,b,h),*dims(w,d,t))
 def detail(vertices,c,n):
  if not orientation:return face(vertices,c,n)
  coords=[point(u-x,z-v,h-y) for u,h,v in vertices]
  if orientation in (2,-1):coords.reverse()
  face(coords,c,(-orientation*n[2],n[1],n[0]) if long else (n[0],n[1],-n[2]))
 office=kind=='教师办公室'
 inset=1.58 if kind=='高三八班' else (2.38 if kind=='高三九班' else min(2.02,L*.16))
 grade=kind=='年级办公室'
 small=kind=='小教室'
 doors=[1.55] if grade else ([L-1.48] if small else [inset,L-inset])
 if orientation:
  inset=2.25 if long else 1.75
  doors=[inset,L-inset]
  X,_,Z=point(L,10,0)
  portals=[]
  for a in doors:
   u,_,v=point(a,-1/scale,0);U,_,V=point(a,1.2/scale,0)
   portals.append([u,v,U,V])
  rooms.append([min(x,X),min(z,Z),max(x,X),max(z,Z),j,'志远楼教室',portals])
 elif office:
  direction=1 if x>0 else -1
  entry=x if direction>0 else x+L
  rooms.append([x,z-10,x+L,z+2.24,j,kind,[[entry-direction*1.2,z+1.06,entry+direction*1.2,z+1.06]]])
 else:
  rooms.append([x,z-10,x+L,z,j,kind,[[x+a,z+.96,x+a,z-1.17] for a in doors]])
 plaster='f5f2e9';frame='59676c';metal='a6aca9';trim='456478'
 # Floor, ceiling, partitions, ceramic skirting and the main ceiling beam.
 B(mid,5,-.12,L,10,.24,'e0d8c9',True)
 B(mid,5,3.415,L,10,.13,plaster,True)
 for a in (.065,L-.065):
  B(a,5,1.68,.13,9.98,3.36,plaster,True)
  B(a,5,.44,.148,9.6,.88,'d8d5c9')
  B(a,5,.06,.172,9.6,.12,'848785')
 B(mid,5,3.196,.32,9.68,.32,plaster)
 # Window walls use a single collision box plus actual transparent panes.
 def windows(a,b,w,n,outer,sill,head):
  H(a,b,1.68,w,.2,3.36)
  wall=brick if outer else 'ffe6d2'
  lining=b+(-.104 if outer and b>0 else .104)
  for lo,hi in [(0,sill),(head,3.36)]:
   B(a,b,(lo+hi)/2,w,.2,hi-lo,wall)
   B(a,lining,(lo+hi)/2,w,.012,hi-lo,plaster)
  pitch=w/n
  pier=.55 if outer else .31
  span=pitch-pier
  h=head-sill
  for k in range(n+1):
   u=a-w/2+pitch*k
   width=pier
   if k in (0,n):
    width=pier/2
    u+=width/2 if not k else -width/2
   B(u,b,sill+h/2,width,.2,h,wall)
   B(u,lining,sill+h/2,width,.012,h,plaster)
  for k in range(n):
   u=a-w/2+pitch*(k+.5)
   panes.append([*point(u,b,sill+h/2),*dims(span,.014,h)])
   crossbar=sill+h*(.34 if outer else .74)
   for s in (-1,1):
    B(u+s*(span/2-.03),b,sill+h/2,.062,.139,h,frame)
    B(u,b,sill+h/2+s*(h/2-.03),span,.143,.062,frame)
   B(u,b,crossbar,span,.136,.071,metal)
   if outer:
    B(u,b+.135,head+.045,span+.19,.19,.09,'ddd6c8')
    B(u,b+.128,sill-.082,span+.086,.05,.045,'827f76')
    for sx in (-1,1):
     B(u+sx*(span/2-.075),b-.088,crossbar+.22,.037,.043,.206,'6d7573')
     B(u+sx*(span/2-.075),b-.116,crossbar+.25,.047,.025,.118,'d6d7ce')
   B(u,b,sill-.034,span+.13,.335,.066,'d0ccc1')
   for lo,hi,divs in [(sill,crossbar,2 if outer else 3),(crossbar,head,3 if outer else 2)]:
    for r in range(1,divs):B(u+span*(r/divs-.5),b,(lo+hi)/2,.042,.078,hi-lo,metal)
 # Keep the low window clear of the rear banner and the sign outside the hall.
 banner=z==31 and not j and x==6
 margin=1.9 if banner else 0
 bays=max(3,round((L-margin)/3.92))
 windows(mid+margin/2,9.9,L-margin,bays,True,.94,2.51 if banner else 2.89)
 if margin:B(margin/2,9.9,1.68,margin,.2,3.36,plaster,True)
 if grade:
  # A single opaque inset on the gallery side, with a fixed sill and mullions.
  a=doors[0]
  for lo,hi in [(0,a-.62),(a+.62,L)]:
   B((lo+hi)/2,.1,1.68,hi-lo,.2,3.36,'ffe6d2',True)
   B((lo+hi)/2,-.013,.103,hi-lo,.032,.206,trim)
  B(a,.1,2.805,1.24,.2,1.11,'ffe6d2',True)
  for s in (-1,1):B(a+s*.596,.1,1.123,.058,.27,2.246,'475861',True)
  B(a,.07,2.254,1.32,.3,.085,'475861')
  B(a+.6,-.103,2.344,2.56,.106,.096,'536875')
  B(a,-.047,2.852,2.24,.091,.51,'244958')
  B(a,-.096,2.623,2.24,.013,.045,'e5bd79')
  sign(x+a,y+2.86,z+.111,kind,.345,white)
  u=(2.37+L-.36)/2
  w=L-2.73
  B(u,-.033,1.86,w,.068,1.58,frame)
  B(u,-.074,1.86,w-.14,.023,1.44,'74949f')
  B(u,-.089,2.404,w-.14,.012,.35,'9bb7be')
  for i in (-1,1):B(u+i*w/6,-.101,1.644,.052,.044,1.063,metal)
  B(u,-.103,2.215,w-.08,.047,.058,metal)
  B(u,-.087,1.043,w+.145,.217,.082,'e3dac6')
 elif office:
  # Close the end of the gallery across its width. The steel leaf retracts north.
  windows(mid,-2.14,L,2,True,1.02,2.74)
  B(mid,-1.05,3.33,L,2.1,.068,plaster)
  B(mid+direction*(mid-.162),-1.06,1.68,.024,2.1,3.36,plaster)
  B(mid+direction*(mid-.18),-1.06,.064,.021,2.1,.128,'878987')
  B(mid+direction*(mid-.075),-1.06,1.68,.15,2.12,3.36,brick,True)
  a=mid-direction*(mid-.084)
  for side in (-1,1):
   B(a,-1.06+side*.85,1.68,.25,.44,3.36,'ffe6d2',True)
   B(a,-1.06+side*.6,1.14,.267,.08,2.28,'475961',True)
  B(a,-1.06,2.82,.25,1.26,1.08,'ffe6d2',True)
  B(a,-1.06,2.274,.29,1.28,.092,'455763')
  B(a,-1.06,.012,.237,1.12,.024,'9ca5a7')
  B(a-direction*.134,-1.06,2.36,.095,1.43,.09,'526574')
  B(mid,-1.05,3.24,1.68,.18,.085,'fffbd4')
 else:
  gap=.755
  side=1.48-gap if small else inset-gap
  for a in (side/2,L-side/2):B(a,.1,1.68,side,.2,3.36,'ffe6d2',True)
  span=L-2*side-2*gap*len(doors)
  centre=mid-gap if small else mid
  windows(centre,.1,span,1 if small else max(2,round(span/2.78)),False,.99,2.76)
  B(centre,-.014,.117,span,.038,.234,trim)
  for a in doors:
   B(a,.1,2.91,2*gap,.2,.90,'ffe6d2',True)
   for s in (-1,1):B(a+s*(gap-.037),.102,1.235,.079,.302,2.47,trim,True)
   B(a,.09,2.44,1.53,.32,.086,trim)
   B(a,.09,.007,1.42,.235,.014,'998e79')
  # Only the front (left, by the board) door of the two named rooms is marked.
  if orientation:
   for a in doors:
    B(a,-.063,2.998,1.88,.124,.548,'25495a')
    sign(*point(a,-.16/scale,2.998),str(number)+' 教室',.355,white,-90*orientation if long else 180)
  elif kind in ('高三八班','高三九班'):
   B(inset,-.063,2.998,1.88,.124,.548,'25495a')
   sign(x+inset,y+2.998,z+.148,kind,.378,white)
 # Curtain fabric has vertical folds and is drawn into a narrow tie at the sill.
 pitch=(L-margin)/bays
 B(mid+margin/2,9.675,2.975,L-margin-.22,.046,.047,frame)
 def curtain(a,s):
  def vertex(t,h,width,shift):
   return (x+a+s*(shift+t*width),y+h,z-9.62+.039*cos(t*8*pi))
  bands=[(2.96,.40,-.066),(1.72,.255,-.087),(1.49,.11,-.04),(1.285,.245,-.102)]
  for k in range(8):
   t=k/8;u=(k+1)/8
   for high,low in zip(bands,bands[1:]):
    detail([vertex(t,*high),vertex(u,*high),vertex(u,*low),vertex(t,*low)],['334964','526c87','445d7a','283f5c'][k%4],(0,0,1))
  B(a,9.62,1.49,.175,.137,.086,'a2b0bd')
 for s in (-1,1):curtain(margin+.34 if s==1 else L-.34,s)
 for k in (1,bays-1):
  a=margin+k*pitch
  B(a,9.574,2.681,1.14,.354,.373,'e2d5b9' if k==1 else 'eeede4')
  B(a,9.388,2.563,.99,.025,.083,'3d484b')
  B(a,9.369,2.53,1.01,.042,.026,metal)
  B(a+.416,9.385,2.718,.091,.026,.039,'72a48d')
 # Suspended pairs of fluorescent tubes, clear of the centre beam.
 for u in ((.155,.384,.616,.845) if L>13 else (.17,.435,.79)):
  a=L*u
  for b in (1.97,5,8.03):
   class_lights.append(point(a,b,2.77))
   for s in (-1,1):
    B(a,b+s*.586,3.139,.022,.022,.439,frame)
    B(a+s*.052,b,2.852,.059,1.51,.048,'ffffef')
   B(a,b,2.91,.197,1.59,.077,'9da4a0')
 if office or grade:
  staff_workspace(B,L,grade)
  return
 room_lockers(B,L)
 teacher_station(B,H,L,10)
 # Dark sliding board with metal surround, chalk tray, eraser and a wall speaker.
 B(.176,5,1.805,.098,5.78,1.64,'69767a',True)
 B(.237,5,1.805,.029,5.65,1.51,'254945')
 B(.262,5,1.805,.039,2.52,1.49,'343e45')
 B(.288,5,1.805,.021,2.42,1.397,'202a35')
 B(.284,5,.984,.22,5.91,.054,'a6aeab')
 B(.319,6.96,1.051,.09,.198,.069,'b68251')
 for k in range(3):B(.35,3.18+k*.21,1.023,.024,.13,.024,white)
 B(.238,8.35,2.762,.19,.38,.41,'d1cebd')
 B(.342,8.35,2.766,.033,.301,.293,frame)
 senior=kind in ('高三八班','高三九班','教室','小教室','志远楼教室')
 if senior:
  # Front of the two senior rooms. Screen text is driven by the school clock.
  B(.301,5,1.805,.014,2.37,1.34,'182e4b')
  for i in range(18):
   B(.311,5-1.14+i*.134,1.56,.008,.136,.62,'264f78' if i<6 else '265984')
  for i,c in enumerate(('589bc9','68bda7','d9a349','4e91de','8874cb')):
   B(.322,5.72-i*.36,1.61,.02,.164,.164,c)
   B(.335,5.72-i*.36,1.61,.01,.075,.065,white)
  B(.175,5,2.944,.046,1.01,.638,'bd202b')
  for h,b,r in [(3.04,4.726,.084),(3.19,4.866,.029),(3.106,4.94,.029),(2.997,4.94,.029),(2.911,4.866,.029)]:
   pts=[(x+.201,y+h+r*cos(i*pi/5)*(1 if i%2==0 else .4),z-b+r*sin(i*pi/5)*(1 if i%2==0 else .4)) for i in range(10)]
   for i in range(0,10,2):
    detail([(x+.201,y+h,z-b),pts[i-1],pts[i],pts[i+1]],gold,(1,0,0))
  for side in (-1,1):
   B(.32,5+side*3.03,2.745,.2,.291,.35,'f1eee3')
   B(.43,5+side*3.03,2.745,.025,.23,.26,'34414a')
   B(.479,5+side*1.55,2.64,.15,1.86,.106,'f8f6ea')
   B(.18,5+side*3.66,1.82,.056,.85,1.09,'d1b894')
   B(.22,5+side*3.66,1.82,.03,.765,1.01,'fbefda')
   B(.24,5+side*3.66,2.18,.02,.71,.155,'ce5646')
   for k in range(6):B(.24,5+side*3.66,2.02-k*.11,.02,.54,.019,'7b8795')
  for k in range(4):
   B(.33,6.7,2.14-k*.12,.012,.61-.06*k,.014,'acbfb3')
 # Three pairs per row. The two cross aisles and both door lanes remain open.
 first=max(3.12,inset+.86)
 last=L-inset-1.22
 rows=17 if long else min(11,round((last-first)/.98)+1)
 if small:first,rows=2.46,1
 cross_aisle=1.25 if long else 0.
 step=(last-first-cross_aisle)/max(1,rows-1)
 for group,b in enumerate((1.87,4.61,7.35) if long else (2.21,4.64,7.07)):
  for r in range(rows):
   a=first+r*step+(cross_aisle if r>=9 else 0.)
   for seat in range(2):
    v=b+seat*.704/scale
    style=(number+group*3+seat+7*r+j)%11
    style=2 if style==0 else (1 if style<5 else 0)
    if kind in ('教室','小教室','志远楼教室'):
     style=3+(r+seat+group+number)%3
    elif senior:
     style=2
     rng=random.Random(int(1000*(x+a))+group*11+seat)
     def pile(cx,cz,h,n,w,d):
      for level in range(n):
       dx=rng.uniform(-.018,.018)
       dz=rng.uniform(-.021,.021)
       B(cx+dx,cz+dz,h+.016,w,d,.032,rng.choice(('f6f3e9','ece4d5','fffeee')))
       B(cx+dx,cz+dz,h+.035,w+.005,d+.005,.006,rng.choice(('668dbe','d18671','c1bb99','54888b','faf6ee')))
       h+=.039
     for t in (-1,1):pile(a,v+t*.143,.57,rng.randint(3,4),.36,.247)
     if rng.random()<.79:pile(a-.081,v+.192,.805,rng.randint(1,6),.261,.194)
     B(a+.049,v-.081,.809,.261,.359,.009,'fffdf2')
     for line in range(5):B(a+.122-line*.037,v-.073,.815,.004,.242,.003,'abb8c3')
     B(a+.086,v-.298,.812,.161,.014,.014,'244b6a')
    desk_batches[style][(x,z,j)].append([*map(lambda q:round(q,4),point(a,v,0))]+([1] if long else []))
   H(a+.20,b+.352/scale,.405,.91,1.392/scale,.81)



def teaching(z,count,floors,name):
 # Extend Lanyue by one structural bay per end without moving the three stairs.
 old_count=count
 axis=old_count*4*.31
 if name=='揽月楼':count+=2
 w=count*4
 half=2.8
 plan.append([0,z,w,12])
 through_hall(z)
 # Facing north, the first classroom left of the central hall becomes a third stair.
 hall_stair=(-12,-6)
 shafts=[(-axis-half,-axis+half),hall_stair,(axis-half,axis+half)]
 for left,right in shafts:
  switchback_stair(left,z+5,right-left,10,north=True,floors=floors,sign_over_flight=(left,right)==hall_stair)
 for j in range(floors):
  y=j*3.6
  # The hall is open at ground level only. All three shafts stay open to the roof.
  gaps=shafts if j else [shafts[0],(hall_stair[0],6),shafts[2]]
  number=0
  for a,b in zip([-w/2]+[end for _,end in gaps],[start for start,_ in gaps]+[w/2]):
   pair=name=='揽月楼' and j==1 and a==-6
   if pair:
    # The former nine-metre classroom is shared equally: 4.5 m per class.
    edges=[a,10.5,b]
   elif a==-w/2:edges=[a,a+8,b]
   elif b==w/2:edges=[a,b-8,b]
   elif name=='揽月楼' and j and a==-6:edges=[a,3,15,b]
   else:
    sections=1 if b-a<20 else (2 if b-a<32 else 3)
    edges=[a+(b-a)*k/sections for k in range(sections+1)]
   for west,east in zip(edges,edges[1:]):
    number+=1
    kind='教室'
    if pair:kind='高三八班' if west==a else '高三九班'
    if west==-w/2 or east==w/2:kind='教师办公室'
    if j==0 and west==axis+half:
     split=(east+west)/2
     school_class(west,z+5,j,split-west,number,'年级办公室')
     school_class(split,z+5,j,east-split,number,'小教室')
    else:school_class(west,z+5,j,east-west,number,kind)
  # Continuous gallery outside the shafts, with a collision rail and end returns.
  box(0,y-.069,z+6.15,w+.24,.258,2.30,'e4d8c3',True)
  box(0,y+3.456,z+6.15,w+.4,.184,2.3,brick)
  if j:
   span=w-16
   hit(0,y+.66,z+7,span,1.24,.16)
   box(0,y+1.115,z+7,span,.076,.095,navy)
   box(0,y+.246,z+7,span,.105,.11,'738891')
   for i in range(int(span/.4)):box(i*.4-span/2,y+.58,z+7,.037,1.04,.046,'819294')
  # Preserve the seeded choices for the rest of campus after replacing the old facade.
  for _ in range(2*(old_count if j else old_count-4)):pick(glass)
  for i in range(count+1):
   X=(i-count/2)*4
   if abs(X)>w/2-8 or any(a<X<b for a,b in shafts) or (not j and abs(X)<6):continue
   if name=='揽月楼' and X==-4:X=-5.87
   box(X,y+1.8,z+7,.39,3.6,.4,'d38270',True)
  for s in (-1,1):box(s*(w/2+.006),y+1.8,z,.012,3.6,10,brick)
  for x in range(-count*2+12,count*2-8,8):box(x,y+3.285,z+6,1.61,.087,.195,'fffbd4')
 H=floors*3.6
 box(0,H+.29,z+1,w+.42,.56,12.53,brick2);pad(0,z+1,w-.24,11.95,'948680',H+.59)
 for i in [-1,0,1]:
  X=i*axis;W=5.12 if i else 6.58
  box(X,H/2+2.58,z+7.31,W,H-2.18,.63,cream)
  box(X,H+1.52,z+7.31,W,.5,.63,white)
  for s in [-1,1]:box(X+s*(W/2-.25),2,z+7.32,.41,4,.4,cream,True)
  pipe((X,H+1.02,z+7.66),(X,H+1.02,z+7.72),.65,red,N=18)
  st=['自强不息',name,'厚德载物'][i+1]
  for j,ch in enumerate(st):sign(X,(H+3.6)/2+((len(st)-1)/2-j)*1.94,z+7.71,ch,1.45 if not i else 1.12,wine,0,1)
 if name=='揽月楼':
  sign(0,H+1.72,z-5.04,'抓住高一  就抓住了高中    抓住高二  就抓住了高考    抓住高三  就抓住了人生',1.82,wine,180)
  for s in [-1,1]:
   box(6.7*s,3.1,z-5.2,11,.94,.28,red)
   sign(6.7*s,3.1,z-5.38,'没有成绩就没有尊严' if s<0 else '教学质量是学校的生命线',.64,cream,180)
   # Keep the condensers outside both banners and below the second floor windows.
   for X in ([15.74,19.48,23.22,26.34,32.96,36.42,40.28] if s<0 else [14.15,16.48,20,26.34,32.96,36.42,40.28]):
    box(X*s,3.76,z-5.32,.87,1.44,.57,'dfd9c9')
    for y in [3.42,4.10]:pipe((X*s,y,z-5.6),(X*s,y,z-5.68),.313,'4d6375')
   # Freestanding illuminated characters on the rear forecourt, either side of the hall.
   x=7.12*s
   front=z-6.52
   box(x,.105,front,2.43,.19,1.1,'484550',True)
   box(x,.237,front,2.31,.09,.98,'a2382c')
   box(x,.29,front,2.33,.04,1.01,'f2bb66')
   box(x,.349,front,2.32,.079,1.0,'722c2d')
   hit(x,1.25,front,2.08,2.28,.47)
   for u in (-.56,.56):box(x+u,.46,front,.125,.15,.163,'8a3731')
   win_letters.append([x,.51,front])
win_letters=[]
teaching(26,24,3,'揽月楼')

def honour_board(x,z):
 box(x+.18,.091,z,1.82,.18,.58,'466590',True)
 box(x+.18,.193,z,1.84,.036,.60,'9cdafa')
 frame=[(-.48,.20),(-1.04,2.63),(.88,3.45),(1.06,.20),(-.48,.20)]
 for (a,b),(u,v) in zip(frame,frame[1:]):
  pipe((x+a,b,z-.09),(x+u,v,z-.09),.074,'89cafa',None,8)
 box(x,1.421,z,1.23,2.43,.116,'203d9e',True)
 sign(x,1.005,z+.084,'鲁明洋',.314,'fff0ab')
 signs[-1].append('honour')
 box(x,.765,z+.077,.78,.013,.01,'ffe795')
 sign(x,.534,z+.084,'清华大学',.243,'fff3bb')
honour_board(50.06,34.47)
teaching(-3,28,4,'腾飞楼')

# Library, canteens, halls, dormitories
building(0,-41,35,22,4,'博 闻 楼','bf705e')
for s in [-1,1]:building(s*23,-41,11,16,3,'','c77c5e')
arch(0,3.98,-29.88,5.24,7)
for s in [-1,1]:
 pad(s*19,-24,19,10,'8cb85e',.03)
 hedge(s*19,-20,18,1.25)
# West dining hall. Keep both stairs facing the south entrance.
def west_steps(x,side):
 # Two straight flights in line with the entrance, open at the front and sides.
 def guard(X,z0,z1,h0,h1):
  for h,r,tone in [(1.02,.049,'744631'),(.52,.025,'4b6874'),(.24,.025,'4b6874')]:
   pipe((X,h0+h,z0),(X,h1+h,z1),r,tone)
  count=ceil(abs(z1-z0)/.68)
  for k in range(count+1):
   t=k/count
   pole(X,h0+(h1-h0)*t,z0+(z1-z0)*t,1.02,.036,'445a66',6)
  hit(X,(h0+h1)/2+.51,(z0+z1)/2,.092,abs(h1-h0)+1.02,abs(z1-z0))
 for start,y in [(-22.02,.06),(-27.32,1.86)]:
  stairs.append([x,5.1,start,start-3.9,y,y+1.8,False])
  for k in range(12):
   z=start-(k+.5)*.325
   top=y+(k+1)*.15
   box(x,top-.18,z,5.1,.36,.325,'b6b1aa')
   box(x,top-.024,z,5.12,.048,.34,'e5e2d6')
   pad(x,z+.115,5,.045,'706558',top+.002)
  for a in (-1,1):
   inset=.22 if y<1 else 0.
   guard(x+a*2.47,start-inset,start-3.9,y+inset*1.8/3.9,y+1.8)
   pipe((x+a*2.25,y-.19,start),(x+a*2.25,y+1.61,start-3.9),.129,'556875',N=6)
 box(x,1.72,-26.62,5.1,.28,1.4,'e5e2d6',True)
 for a in (-1,1):
  guard(x+a*2.47,-25.92,-27.32,1.86,1.86)
  box(x+a*2.24,.83,-26.62,.21,1.66,.24,'677c81',True)
 guard(x-side*2.61,-22.2,-31.22,3.66,3.66)
 # Open rail keeps the underside of the low flight clear.
 guard(x-side*2.61,-22.2,-27.9,.06,.06)
 # The only break in the facade is the ground-floor opening at the first tread.
 for a in (-1,1):
  box(x+a*2.18,1.57,-22.1,.74,3.14,.2,'eacaa9',True)
  box(x+a*1.815,1.53,-22.1,.08,3.06,.26,cream)
  pole(x+a*1.73,.12,-22.16,1.1,.05,'445a66')
  pipe((x+a*1.73,1.2,-22.16),(x+a*2.47,1.52,-23),.048,'744631')
 box(x,3.36,-22.1,5.1,.6,.2,'eacaa9',True)
 box(x,3.36,-21.975,3.7,.51,.105,'157258' if side<0 else 'a13d30')
 sign(x,3.36,-21.91,'二 楼   /   '+('清 真 窗 口' if side<0 else '普 通 窗 口'),.292,white)
 glazed_wall(x,-22.1,3.66,True,1,5.1,2,facade='eacaa9')
 box(x,7.12,-22.1,5.1,.24,.28,cream)
 for y in (.06,3.66):
  glazed_wall(x+side*2.45,-26.61,y,False,side,9.22,2,facade='eacaa9')
  box(x+side*2.45,y+3.48,-26.61,.26,.24,9.22,cream)
 for z in (-24.4,-29.6):box(x,6.93,z,2.1,.11,.23,'fffce6')

serving=[]
def server(x,y,z,east,name,no):
 # Local Z points out across the serving counter.
 state=R.getstate()
 def point(u,h,v):return (x-v,y+h,z+u) if east else (x+u,y+h,z+v)
 def ball(u,h,v,w,a,d,c):orb(*point(u,h,v),d if east else w,a,w if east else d,c,12,8)
 def block(u,h,v,w,a,d,c):box(*point(u,h,v),d if east else w,a,w if east else d,c)
 def line(a,b,r,c):pipe(point(*a),point(*b),r,c,N=9)
 apron=('247b77','446b97','a34c47')[no%3]
 skin=('efb089','fbd1a8','e9ae80')[no%3]
 ball(0,1.29,0,.295,.367,.22,'f8f5eb')
 block(0,1.26,.204,.385,.284,.048,apron)
 for side in [-1,1]:
  line((side*.14,1.355,.205),(side*.105,1.502,.145),.027,apron)
  line((side*.237,1.414,0),(side*.34,1.224,.13),.095,'fff8ed')
  line((side*.34,1.224,.13),(side*.28,1.32,.36),.074,'fff8ed')
  ball(side*.28,1.32,.36,.083,.082,.073,'91ced8')
 ball(0,1.702,0,.271,.267,.226,skin)
 ball(0,1.855,-.021,.289,.161,.222,'352e33')
 for side in (-1,1):
  ball(side*.099,1.735,.212,.024,.037,.016,'372734')
  line((side*.06,1.789,.207),(side*.137,1.802,.181),.009,'493635')
  line((side*.16,1.649,.22),(side*.256,1.7,.011),.009,white)
 ball(0,1.593,.185,.186,.111,.075,'b6e2e1')
 ball(0,1.939,0,.313,.154,.275,'fffdf7')
 block(0,1.862,.078,.532,.074,.328,'e5eff1')
 line((.28,1.465,.315),(.32,1.236,.735),.019,'69757d')
 ball(.32,1.228,.735,.109,.041,.102,'a2b5b7')
 if name!='餐具回收':serving.append([*point(0,0,1.96),name,east,no])
 R.setstate(state)

def west_hall():
 plan.append([-83,-40,37.6,36])
 for side in (-1,1):west_steps(-83+side*16.25,side)
 for j in range(2):
  y=.06+j*3.6
  for z,d,w in [(-26.61,9.22,27.4),(-44.61,26.78,37.6)]:
   box(-83,y-.12,z,w,.24,d,'e3ded2',True)
  box(-83,y+1.68,-57.9,37.6,3.36,.2,cream,True)
  box(-83,y+3.48,-57.9,37.68,.24,.28,cream)
  box(-83,y+3.48,-22.1,27.4,.24,.28,cream)
  for s in (-1,1):
   glazed_wall(-83+s*8.1,-22.1,y,True,1,11.2,4,facade='eacaa9')
   glazed_wall(-83+18.7*s,-44.61,y,False,s,26.78,7,facade='eacaa9')
   box(-83+18.7*s,y+3.48,-44.61,.26,.24,26.78,cream)
   for a in [5,9,14.5]:
    for i in range(7):
     if a>10 and i<3:continue
     x=-83+s*a
     z=-27.65-i*3.44
     box(x,y+.75,z,2.54,.086,.76,'c7d8d8')
     for t in (-1,1):
      box(x+t*1.04,y+.35,z,.12,.7,.71,stone)
      box(x,y+.21,z+t*.75,2.34,.09,.08,stone)
      for u in (-1,0,1):
       pole(x+u*.87,y,z+t*.74,.39,.062,stone)
       pole(x+u*.87,y+.41,z+t*.74,.079,.231,'34a4d0' if (u+i)%2 else 'ee8b38')
     hit(x,y+.4,z,2.55,.8,1.82)
   for a in (3,11.4):
    for z in (-30,-40,-50):
     x=-83+s*a
     box(x,y+1.68,z,.46,3.36,.46,white,True)
     box(x,y+2.16,z+.24,.36,.64,.03,red)
     box(x,y+3.24,z,.65,.24,10,cream)
   for z in (-24.7,-30,-35.3,-40.6,-45.9,-51.2):
    for a in (6.8,15.6):
     if a>12 and -36<z<-25:continue
     box(-83+s*a,y+3.16,z,2.25,.095,.25,'fffce7')
  if j:glazed_wall(-83,-22.1,y,True,1,5,2,facade='eacaa9')
  else:
   for s in (-1,1):box(-83+s*2.39,1.64,-22,.24,3.28,.52,navy,True)
   box(-83,3.29,-22.1,5,.26,.2,cream,True)
  for i,label in enumerate(['面 食','家常菜','烩 面','米 饭','炒 菜','汤 粥']):
   x=-98+i*6
   halal=j and i<3
   tone='157258' if halal else 'b84432'
   server(x,y,-53.96,False,('清真' if halal else '')+label.replace(' ',''),i)
   box(x,y+1.68,-54.66,6,3.36,.45,cream,True)
   panel(x,y+1.68,-54.39,5.48,1.62,'537381')
   panel(x,y+2.87,-53.69,5.94,.78,tone)
   sign(x,y+2.87,-53.59,('清真 · ' if halal else '')+label,.48,white)
   box(x,y+.54,-53.38,6,1.08,.8,'e3d5bc',True)
   box(x,y+1.07,-53.34,6,.13,1.23,stone)
   box(x,y+.82,-52.96,5.9,.105,.04,tone)
   for a in (-1,1):
    box(x+a*2.74,y+1.79,-53.21,.062,1.34,.07,'cad3d4')
    box(x+a*2.68,y+.52,-52.967,.042,.95,.04,'b7ac9c')
   box(x,y+2.4,-53.32,5.62,.076,.89,'aec2c5')
   box(x,y+2.34,-53.13,5.18,.045,.12,'fff7de')
   for k in range(-2,3):box(x+k*.94,y+1.153,-53.16,.82,.08,.66,'b3bbbe')
   for k in range(-2,3):pole(x+k*.94,y+1.14,-53.16,.11,.27,pick(['fe9841','f7e780','70a35c']))
  for s in (-1,1):box(-83+18.4*s,y+1.68,-54,.8,3.36,.45,cream,True)
 # Retain the upper storey's silhouette.
 box(-83,7.12,-40,37.6,.24,36,'f6f1e4',True)
 box(-83,9.34,-40,37.6,4.2,36,'e7c99d',True)
 box(-83,11.6,-40,38.06,.32,36.46,'9bc8d6')
 for s in (-1,1):
  for i in range(5):window(-83+s*(4.13+i*3.26),9.27,-22,2.38,2.04)
  for i in range(9):box(-83+18.84*s,9.27,-55+i*3.8,.11,2,2.45,'628ca3')
 box(-83,3.83,-21.24,7.61,1.37,2.02,wine)
 sign(-83,3.83,-20.19,'西 餐 厅',.93,cream)

state_before_west=R.getstate()
west_hall()
R.setstate(state_before_west)
for _ in range(24):pick(glass)
for _ in range(30):pick(range(3))

# East canteen. Keep the old facade's random stream for the rest of campus.
for _ in range(3*2*(12+7)):pick(glass)
# Rotate both switchbacks into the hall. Entry is on the east, off the centre aisle.
DINING_CENTRES=(-52.6,-29.4)
def east_dining():
 plan.append([92,-41,44,38])
 frame='2b4759';iron='344552';tile='ede6d8'
 def portal(x,z,west=False,side=1):
  def part(u,y,v,w,h,d,c=None,solid=False):
   q=(x-v,y,z+u,d,h,w) if west else (x+u,y,z+side*v,w,h,d)
   if c:box(*q,c,solid)
   else:panes.append(q)
  for s in [-1,1]:
   part(s*1.95,1.68,0,.1,3.36,.18,frame,True)
   if west:
    # Sliding leaves, parked at the sides of a clear two-metre opening.
    part(s*1.48,1.36,0,.94,2.6,.035)
    hit(x,1.36,z+s*1.48,.07,2.6,.94)
    part(s*1.02,1.36,0,.07,2.64,.12,frame)
    for h in [.1,1.01,2.62]:part(s*1.48,h,0,.94,.073,.11,frame)
    part(s*1.15,1.31,.1,.046,.58,.055,gold)
    continue
   part(s*1.82,1.36,-.88,.085,2.56,1.72,'466375',True)
   for v in [-1.72,-.04]:part(s*1.82,1.36,v,.085,2.64,.07,frame)
   for h in [.08,1,2.65]:part(s*1.82,h,-.88,.08,.076,1.76,frame)
   part(s*1.73,1.24,-1.51,.056,.62,.052,gold)

  hit(x,3,z,.34 if west else 4,.83,4 if west else .34)
  part(0,2.69,0,4,.12,.2,frame)
  part(0,3,0,4,.54,.08,None if west else frame)
  part(0,3.3,0,4,.12,.2,frame)
  part(0,2.95,-.13,1.32,.35,.08,'12765b')
  sign(x+(.19 if west else 0),2.95,z if west else z-side*.19,'安全出口',.208,white,90 if west else (180 if side==1 else 0))
 for z in [-48,-34]:
  sign(69.91,2.95,z,'东餐厅',.25,white,-90)
  portal(70.1,z,True)
 for a,b in [(-60,-50),(-46,-36),(-32,-22)]:
  z=(a+b)/2
  box(70.1,1.71,z,.2,3.42,b-a,'cd7059',True)
  box(70.21,1.71,z,.02,3.42,b-a,white)
  box(69.97,.24,z,.08,.48,b-a,'9b5144')
 for z in [-48,-34]:
  box(69.3,3.39,z,1.96,.15,5.1,'426475')
  box(68.32,3.4,z,.075,.12,5.12,cream)
  for s in [-1,1]:
   box(69.96,1.72,z+2.12*s,.3,3.44,.24,cream)
 for s in [-1,1]:
  z=-41+s*18.9
  # North and south entry doors
  portal(92,z,side=s)
  for side in [-1,1]:glazed_wall(92+side*12,z,.06,True,s,20,5)
  box(92,3.34,z+s,7,.2,2.42,cream)
  box(92,3.98,z+s*2,6.8,1.16,.23,wine)
  sign(92,3.97,z+s*2.14,'东 餐 厅',.8,cream,0 if s==1 else 180)
 for z in DINING_CENTRES:
  switchback_stair(89.31,z-2.8,5.6,9.76,west=True,enclosed=True,floors=3)
 box(92,12.54,-41,44.7,.28,38.7,cream,True)
 for j in range(3):
  y=.06+j*3.6
  # Solid floor strips around both stair wells
  strips=[(74.775,-41,9.55,38),(101.655,-41,24.69,38)]
  for a,b in [(-60,-55.4),(-49.8,-32.2),(-26.6,-22)]:
   strips.append((84.43,(a+b)/2,9.76,b-a))
  for x,z,w,d in strips:
   box(x,y-.12,z,w,.24,d,tile,True)
  if j:
   glazed_wall(70.1,-41,y,False,-1,38,9)
   for s in [-1,1]:glazed_wall(92,-41+18.9*s,y,True,s,44,12)
   for s in [-1,1]:
    box(92,y-.12,-41+19*s,44.2,.24,.2,brick2)
    box(92+22*s,y-.12,-41,.2,.24,38.2,brick2)
  glazed_wall(113.9,-41,y,False,1,38,9)
  if j==2:
   for s in [-1,1]:
    box(92,11.51,-41+s*18.9,44,1.82,.2,brick,True)
    box(92+s*21.9,11.51,-41,.2,1.82,38,brick,True)
   continue
  for x in range(71,114):
   if 79.55<x<89.31:
    for a,b in [(-59.8,-55.4),(-49.8,-32.2),(-26.6,-22.2)]:pad(x,(a+b)/2,.018,b-a,'cabbad',y+.004)
    continue
   pad(x,-41,.018,37.6,'cabbad',y+.004)
  for z in range(-59,-22):
   if 8.8<abs(z+41)<14.4:
    for X,w in [(74.875,9.35),(101.555,24.49)]:pad(X,z,w,.018,'cabbad',y+.005)
   else:pad(92,z,43.6,.018,'cabbad',y+.005)
  for x in [76,84.8,98,105]:
   for z in [-55,-44.4,-37.6,-27]:
    if x==84.8 and abs(z+41)>8:continue
    X=x+(3.5 if x==105 else -3.5)
    box(X,y+1.68,z,.59,3.37,.59,white,True)
    box(X,y+.39,z,.61,.78,.61,'b7c5c2')
    box(X,y+2.17,z+.32,.49,.73,.048,frame)
    box(X,y+2.17,z+.35,.42,.58,.023,'6aacac')
   for z in [-57,-52,-45,-38,-31,-25]:
    if x==84.8 and abs(z+41)>9:continue
    for a in [-1,1]:box(x+a,y+3.14,z,.024,.45,.024,iron)
    box(x,y+2.91,z,2.38,.081,.22,'fffbd8')
   for z in [-57.6,-52.8,-50.6,-45.5,-43.3,-38.7,-36.5,-31.4,-29.2,-24.4]:
    if x==84.8 and abs(z+41)>7:continue
    box(x,y+.78,z,5.96,.092,.78,'d0dadd')
    hit(x,y+.39,z,5.98,.78,1.79)
    for s in [-1,1]:
     box(x,y+.25,z+s*.73,5.57,.09,.083,iron)
     for a in [-2.5,0,2.5]:box(x+a,y+.37,z+s*.28,.085,.74,.95,iron)
     for k in range(6):
      X=x+(k-2.5)*.98
      box(X,y+.35,z+s*.73,.073,.22,.072,iron)
      pole(X,y+.436,z+s*.73,.076,.234,'287cad',8)
  for k,label in enumerate(['早餐','手工面','家常菜','米饭','小炒','烩面','蒸饺','汤粥','水果','餐具回收']):
   z=-56.3+k*3.4
   server(111.98,y,z,True,label,k)
   box(113.14,y+1.68,z,1.31,3.36,3.4,white,True)
   box(112.39,y+1.62,z,.16,1.3,3.14,frame)
   box(111.5,y+.52,z,.89,1,3.36,'96abaa',True)
   box(111.35,y+1.03,z,1.24,.1,3.4,'dde4df')
   box(111.77,y+2.71,z,.21,.76,3.25,wine if j==0 else '266569')
   sign(111.64,y+2.71,z,'%02d  '%(k+1)+label,.36,white,-90)
   for n,c in enumerate(['f8c65c','8fb854','d87941']):
    pole(111.36,y+1.09,z+n-1,.09,.32,stone)
    pole(111.36,y+1.18,z+n-1,.045,.285,c)
  for s in [-1,1]:
   for dist in [5,13]:
    z=-41+s*dist
    pad(92,z,.55,.73,'22725b',y+.014)
    pad(92,z-.08*s,.079,.32,white,y+.016)
    face([(91.81,y+.017,z+.06*s),(92.19,y+.017,z+.06*s),(92,y+.017,z+.26*s)],white,(0,1,0))
   for x in [91.1,92.9]:box(x,y+3.24,-41+s*12,.026,.32,.026,iron)
   sign(92,y+2.88,-41+s*12.07,'东餐厅  /  '+str(j+1)+'F',.25,white,0 if s>0 else 180)
   hit(92,y+3,-41+s*12,2.25,.88,.18)
   box(92,y+2.88,-41+s*12,2.22,.49,.1,'187561')
   sign(92,y+2.88,-41+s*11.93,str(j+1)+'F  安全出口',.264,white,180 if s>0 else 0)
 # Auditorium, stage facing west
 box(111.2,7.53,-41,5.2,.54,31,'92523b',True)
 for k in range(3):box(107.85+k*.3,7.35+.09*k,-41,.31,.18*(k+1),4,'ca8960')
 box(113.42,9.82,-41,.42,5.1,37.4,'451828',True)
 for i in range(96):pole(113.1,7.8,-58.1+i*.36,4.44,.23,['8b142c','b02c3d'][i%2],8)
 for z,w in [(-41,16),(-53,6),(-29,6)]:
  box(112.71,9.39,z,.23,3.07,w+.22,'101625')
  box(112.57,9.39,z,.06,2.92,w,'193251')
  for h in [8.07,10.7]:box(112.52,h,z,.06,.034,w-.29,'e9b95a')
  sign(112.47,9.65,z,'一 张 成 绩 单' if w==16 else '青春有梦',.91 if w==16 else .6,white,-90)
  sign(112.47,8.67,z,'新郑市实验高中',.32,gold,-90)
 box(110.8,11.74,-41,.26,1.04,32,'251727')
 sign(110.64,11.72,-41,'冲刺圆梦定乾坤    ·    2026 届高三年级动员大会',.74,'ff4848',-90)
 for i in range(16):
  z=-56+i*2
  box(111.4,11.98,z,.24,.86,.23,iron)
  pole(111.4,11.1,z,.44,.233,'232336')
  pole(111.4,11.08,z,.04,.19,'ffdeb2')
 box(109.75,8.35,-51,.84,1.13,1.42,'833932',True)
 box(109.75,8.93,-51,1.09,.1,1.61,wood)
 for i in range(12):
  x=105.45-1.38*i
  for s in [-1,1]:
   for offset in [4.92,12.7]:
    z=-41+s*offset
    hit(x,7.81,z,.89,1.1,6.25)
    box(x,7.52,z,.23,.52,6.1,iron)
    for k in range(8):
     Z=z+(k-3.5)*.78
     box(x,7.77,Z,.74,.16,.73,'ac253a')
     box(x-.31,8.02,Z,.17,.94,.71,'982139')
     box(x-.31,8.35,Z,.198,.43,.72,'f4ebdf')
     box(x,7.93,Z+.36,.76,.11,.072,wood)
    if offset==4.92:sign(x-.43,8.34,z-s*2.73,str(i+1)+'排',.14,wine,-90)
   if i%2==0:
    box(x,7.5,-41+1.12*s,.17,.48,.19,stone)
    box(x,7.76,-41+1.12*s,.44,.09,.46,'558ec0')
 for x in [74,80,89,95,101,106]:
  for z in range(-56,-24,5):
   if x<88 and abs(z+41)>8:continue
   box(x,12.32,z,.19,.1,3.37,'fffbe7')
east_dining()


for z in [-51,-37]:
 box(55.8,.22,z,1.52,.44,10.28,'9d604b',True)
 box(55.8,.455,z,1.62,.07,10.38,'e8d8bd')
 pad(55.8,z,1.28,9.92,'4c7a3e',.465)
# x,z is the centre of the entrance facade. Rotate around it to face the campus.
public_entries=[]
def amenities(x,z,bath=False,east_facing=False):
 axis=-1 if east_facing else 1
 def X(u):return x+axis*u
 def Z(v):return z+axis*v
 half=7 if bath else 8.5
 width=2*half
 H=5.25 if bath else 4.45
 brickwall='a95848';tile='f4f2e8';metal='82969b';joint='c2c6bf'
 plan.append([X(12),z,24,width])
 def B(u,y,v,w,h,d,c,solid=False):box(X(u),y,Z(v),w,h,d,c,solid)
 B(12,H,0,24.75,.24,width+.58,cream,True)
 B(12,H+.17,0,24.48,.12,width+.34,'475964')
 B(23.86,H/2,0,.28,H,width,brickwall,True)
 B(12,H/2,0,24,H,.18,tile,True)
 pad(X(12),z,24,width,'d2cec1',.075)
 pad(X(-1.42),z,2.84,width,'d8c5ae',.066)
 for i in range(1,40):pad(X(i*.6),z,.012,width-.1,'b3aea3',.076)
 n=int(half/.6)
 for i in range(-n,n+1):pad(X(12),Z(i*.6),23.9,.012,'b3aea3',.077)
 for s in (-1,1):
  color='ad5159' if s<0 else '326484'
  door=s*(half-1.52)
  public_entries.append([x,Z(door),axis,s,z,half,H])
  B(12,H/2,s*(half-.13),24,H,.26,brickwall,True)
  for i in range(8):window(X(1.5+i*3),H-.94,Z(s*half),2.21,.86,axis*s,5)
  for v,d in [((half-2.5)/2,half-2.5),(half-.27,.54)]:
   B(.14,H/2,s*v,.28,H,d,brickwall,True)
   B(-.01,.68,s*v,.05,1.34,d,'eae8da')
  B(.14,(H+2.7)/2,door,.28,H-2.7,1.96,brickwall,True)
  B(-.06,2.99,door,.16,.56,2.04,color)
  sign(X(-.152),2.99,Z(door),('女' if s<0 else '男')+(' 浴 室' if bath else ' 厕'),.34,white,-90*axis)
  B(-.71,3.34,door,1.72,.12,2.66,'567784')
  for j in [-1,1]:B(-.01,1.36,door+j*.97,.25,2.72,.086,'57666c')
  mid=s*(half-2.14)/2
  B(.01,H-.87,mid,.14,.98,half-2.85,cream)
  B(-.072,H-.87,mid,.04,.83,half-3.01,'486472')
  bars=7 if bath else 9
  for j in range(bars):B(-.107,H-.87,mid+((j+.5)/bars-.5)*(half-3.01),.052,.85,.052,white)
  B(-.113,H-.87,mid,.058,.046,half-3,white)
  for v in [s*.105,s*(half-.28)]:
   B(12,1.5,v,23.5,3,.042,tile)
   for i in range(1,7):B(12,i*.42,v,23.5,.015,.055,joint)
   for i in range(1,28):B(i*.84,1.5,v,.014,3,.056,joint)
  for u in [3,8,13,18,22]:
   B(u,H-.22,half*.5*s,1.75,.15,.35,metal)
   B(u,H-.31,half*.5*s,1.6,.06,.29,'fffde5')
  if bath:
   for i in range(12):
    u=5.25+1.48*i
    B(u,1.18,s*.21,.055,2.28,.067,metal)
    B(u,2.32,s*.49,.06,.06,.62,metal)
    B(u,2.27,s*.78,.23,.064,.23,'576e78')
    B(u,.98,s*.265,.21,.09,.12,'628a9a')
    B(u,1.17,s*6.38,1.45,2.34,.61,'80b8c2',True)
    for j in [-.36,.36]:
     B(u+j,1.17,s*6.06,.678,2.25,.04,'498897')
     B(u+j,1.14,s*6.012,.09,.19,.053,cream)
   B(12,.39,s*4.6,13,.7,.56,'bb9674',True)
   continue
  # Tiled, open-front low partitions with a continuous recessed channel.
  for row in [1,half-1.17]:
   for offset in [-.56,.56]:
    B(13,.136,s*(row+offset),19.8,.135,.79,'c8bfad')
   B(13,.088,s*row,19.8,.02,.34,'514b46')
   for i in range(13):
    u=3.4+i*1.6
    B(u,.86,s*row,.15,1.66,1.86,tile,True)
    B(u,1.71,s*row,.19,.049,1.89,'b5b1a6')
    edge=s*(row+(.87 if row<3 else -.87))
    B(u,.86,edge,.55,1.66,.16,tile,True)
    B(u,1.71,edge,.58,.05,.19,metal)
    for y in [.44,.86,1.28]:
     B(u,y,edge,.56,.014,.17,joint)
     B(u,y,s*row,.16,.014,1.86,joint)
  for i in range(3):
   u=6+i*7
   B(u,.089,s*half*.5,.42,.02,.42,metal)
   for j in range(6):B(u-.15+j*.06,.101,s*half*.5,.027,.01,.36,'404c50')
 if not bath:
  B(-.5,.6,0,.89,.24,11.35,'eceae1',True)
  B(-.5,.73,0,.71,.04,11.2,'93b9bf')
  B(-.92,.78,0,.12,.27,11.4,tile)
  for j in range(-5,6,2):B(-.49,.32,j,.71,.54,.22,'c0b7a6')
  for j in [-1,1]:B(-.5,.79,j*5.66,.9,.25,.11,tile)
  B(-.107,1.17,0,.08,.08,11.22,metal)
  for i in range(14):
   v=(i-6.5)*.8
   B(-.32,1.18,v,.45,.073,.074,'a6b6be')
   B(-.53,1.118,v,.079,.163,.079,metal)
   B(-.29,1.26,v,.06,.16,.06,metal)
   B(-.29,1.36,v,.085,.05,.215,'367998')
   B(-.53,.756,v,.108,.013,.11,'415458')
  for j in [-1,1]:
   B(-.058,2.27,3.3*j,.056,1.23,.86,'5399ac')
   B(-.093,2.27,3.3*j,.024,1.04,.72,'c1e1d9')
   for k in range(4):B(-.11,2.53-k*.16,3.3*j,.018,.046,.48,'448a97')
amenities(96,-3,True)
amenities(96,12.5)
# Set the back 20 cm inside the fence, halfway between the two table rows.
table_rows=(18,33)
amenities(-85.8,sum(table_rows)/2,east_facing=True)
def dorm_entry(x,z,s,name):
 # Two leaves opened inward, flanked by fixed glazed panels.
 frame='345164'
 half=2.1
 pane=half-1.3
 box(x,3.081,z,2*half,.678,.2,brick,True)
 box(x,2.76,z,2*half,.11,.26,frame)
 for side in (-1,1):
  X=x+side*(1.3+pane/2)
  hit(X,1.41,z,pane,2.7,.16)
  panes.append([X,1.52,z,pane,2.37,.021])
  box(X,.2,z,pane,.28,.13,frame)
  box(X,1.04,z,pane,.086,.132,frame)
  for k in range(3):box(x+side*(1.3+k*(pane-.05)/2),1.41,z,.105,2.7,.145,frame)
  X=x+side*1.31
  Z=z-s*.62
  hit(X,1.39,Z,.105,2.66,1.26)
  panes.append([X,1.43,Z,.024,2.44,1.14])
  for h in (.164,1.04,2.655):box(X,h,Z,.108,.105,1.26,frame)
  for dz in (0,1.21):box(X,1.4,z-s*dz,.11,2.6,.094,frame)
  pole(X-side*.094,.96,z-s*1.06,.64,.028,gold)
  X=x+side*3.292
  box(X,1.662,z+s*2.179,.287,3.324,.287,white,True)
  box(X,.287,z+s*2.179,.41,.574,.41,'785246')
 box(x,3.407,z+1.181*s,7.44,.308,2.651,cream)
 box(x,4.014,z+2.379*s,6.89,1.092,.372,'97383a')
 sign(x,4.037,z+2.609*s,name,.718,'ffe5ae',0 if s>0 else 180)
 pad(x,z,2.53,.34,'b6a694',.069)

# One shared four-bunk mesh, instanced by wing and storey.
bunk_groups=defaultdict(list)
def bunk_model():
 global model_key
 model_key='bunks'
 steel='48555b';edge='748389'
 for side in (-1,1):
  x=side*1.38
  for end in (-1,1):
   z=end*1.16
   hit_x=x-side*.505
   for a in (-1,1):
    for b in (-1,1):
     box(x+a*.475,1.08,z+b*.987,.06,2.16,.06,steel)
     box(x+a*.475,2.162,z+b*.987,.065,.034,.065,edge)
    box(x,1.92,z+a*.987,.98,.06,.048,steel)
    for k in range(-2,3):box(x+k*.155,1.765,z+a*.987,.025,.31,.03,edge)
   for h in (.415,1.57):
    box(x,h,z,1,.085,2,steel)
    box(x,h+.055,z,.91,.044,1.94,'d3a46f')
    for k in range(7):pad(x,z+(k-3)*.27,.89,.26,['e0b783','d9ae7b','ebc798'][k%3],h+.079)
   # Guard, pressed panel, and welded ladder at the centre gap.
   box(hit_x,1.83,z+end*.22,.04,.31,1.31,'abb8b8')
   for h in (1.67,2.):box(hit_x,h,z+end*.22,.053,.047,1.39,steel)
   for k in (-1,0,1):box(hit_x,1.83,z+end*.22+k*.64,.057,.33,.032,edge)
   for a in (-1,1):box(hit_x-side*.055,.97,z-end*.71+a*.22,.052,1.94,.05,steel)
   for k in range(5):box(hit_x-side*.055,.29+k*.314,z-end*.71,.055,.044,.47,edge)
  box(side*1.898,.079,0,.035,.158,5.58,steel)
 for k in range(-3,4):pad(k*.59,0,.009,5.58,'bbbcb8',.005)
 for k in range(-4,5):pad(0,k*.6,3.81,.009,'bbbcb8',.005)
 for t in (-1,1):box(0,3.27,t*1.25,1.24,.09,.18,'fffde5')
bunk_model()
model_key=None

def dorm_wc(x,z,y,j,direction,girls):
 # A single recessed wash area. Across the central aisle are two equal, inward-facing entrances.
 def B(u,h,v,w,t,d,c,solid=False):
  box(x+u,y+h,z+direction*v,w,t,d,c,solid)
 tile='f4f2e8';metal='82969b';joint='c2c6bf'
 B(0,1.68,8.15,6.6,3.36,.2,'bf6b58',True)
 B(0,1.68,8.03,6.44,3.36,.05,tile)
 B(0,.012,4.885,6.44,.024,6.24,'d2cec1')
 for n in range(-5,6):
  B(n*.57,.026,4.885,.013,.006,6.24,'afa99e')
  B(0,.026,4.885+n*.59,6.44,.006,.013,'afa99e')
 for n in range(1,8):B(0,n*.42,7.998,6.44,.016,.024,joint)
 for n in range(-7,8):B(n*.42,1.64,7.998,.013,3.28,.024,joint)
 for s in (-1,1):
  B(s*2.41,1.68,1.7,1.78,3.36,.17,tile,True)
  B(s*2.41,.48,1.7,1.78,.96,.19,'adc6c1')
  B(s*2.41,.08,1.7,1.78,.16,.22,'536775')
  B(s*3.196,1.64,4.905,.044,3.28,6.23,tile)
  for n in range(1,8):B(s*3.17,n*.42,4.895,.018,.014,6.21,joint)
  for n in range(11):B(s*3.17,1.64,1.96+n*.56,.014,3.28,.014,joint)
  # Door normals run along X. No glass or signs.
  for v,d in ((2.72,2.04),(6.655,2.79)):B(s*1.51,1.68,v,.12,3.36,d,tile,True)
  B(s*1.51,2.91,4.50,.12,.90,1.52,tile,True)
  for v in (3.74,5.26):B(s*1.51,1.24,v,.18,2.48,.07,'546b71')
  B(s*1.51,2.46,4.50,.18,.08,1.56,'546b71')
  # Both open bays have their own clear approach from the side entrance.
  for v in (2.73,6.64):
   for dx in (-.47,.47):B(s*(2.37+dx),.091,v,.62,.123,1.67 if v<4 else 2.41,'c8bfad')
   B(s*2.37,.04,v,.30,.025,1.67 if v<4 else 2.41,'514b46')
   edge=3.60 if v<4 else 5.40
   B(s*2.86,.86,edge,.62,1.66,.14,tile,True)
   B(s*2.86,1.71,edge,.64,.05,.17,metal)
   for h in (.44,.86,1.28):B(s*2.86,h,edge,.63,.014,.16,joint)
  # Wash troughs face one another on the two side walls beside the doorways.
  B(s*1.21,.67,2.72,.54,.19,1.72,'eceae1',True)
  B(s*1.21,.775,2.72,.45,.027,1.62,'93b9bf')
  B(s*.944,.79,2.72,.09,.23,1.72,tile)
  for v in (1.9,3.54):B(s*1.21,.79,v,.53,.24,.084,tile)
  for v in (2.12,3.29):B(s*1.24,.33,v,.13,.65,.14,metal)
  B(s*1.39,1.18,2.72,.075,.074,1.72,metal)
  B(s*1.39,1.68,1.85,.08,3.36,.08,metal)
  for v in (2.33,3.13):
   B(s*1.27,1.18,v,.31,.073,.071,'a6b6be')
   B(s*1.14,1.117,v,.079,.163,.079,metal)
   B(s*1.32,1.26,v,.06,.16,.06,metal)
   B(s*1.32,1.36,v,.085,.05,.215,'367998')
   B(s*1.14,.796,v,.11,.013,.108,'415458')
 for v in (2.88,5.9):
  B(0,3.24,v,1.6,.09,.29,'fffde5')
  B(0,.037,v,.42,.02,.42,metal)
  for n in range(6):B(-.15+n*.06,.049,v,.027,.01,.36,'404c50')
 rooms.append([x-3.3,min(z+direction*1.7,z+direction*8.15),x+3.3,max(z+direction*1.7,z+direction*8.15),j,'卫生间',[],2 if girls else 1])



def dorm_curtains(x,z,y,normal,end_wall=False):
 # A pair of pleated panels on the room side of the glass.
 def piece(u,v,h,w,d,t,c):
  if end_wall:box(x-normal*v,y+h,z+u,d,t,w,c)
  else:box(x+u,y+h,z-normal*v,w,t,d,c)
 piece(0,.235,2.846,2.55,.052,.051,'555769')
 for side in (-1,1):
  for n in range(10):
   u=side*(1.13-.096*n)
   shade=('657d9b','819eb7','acc2ce','91abc0')[n%4]
   piece(u,.226+.032*cos(n*pi/2),1.924,.102,.064,1.786,shade)
   piece(u,.226+.032*cos(n*pi/2),1.106,.103,.076,.041,'e6d8bf')
  piece(side*1.14,.235,2.786,.052,.071,.134,'c4ac84')

def west_lobby(x,z):
 # Open pair of framed glass doors facing the north-gate road.
 frame='314957'
 box(x,3.015,z,.2,.81,3.4,brick,True)
 for s in [-1,1]:
  box(x,1.32,z+s*1.48,.22,2.6,.44,frame,True)
  box(x-.125,1.36,z+s*1.48,.036,2.26,.275,'82adbc')
  Z=z+s*1.234
  panes.append([x+.62,1.335,Z,.02,2.41,1.18])
  hit(x+.62,1.35,Z,1.22,2.6,.1)
  for a in [0,1.21]:box(x+a,1.35,Z,.077,2.56,.092,frame)
  for h in [.135,1.03,2.585]:box(x+.61,h,Z,1.29,.096,.107,frame)
  pole(x+1.06,.87,Z-s*.084,.56,.035,gold)
  box(x-1.88,1.58,z+s*2.62,.29,3.16,.29,cream,True)
  box(x-1.88,.29,z+s*2.62,.4,.58,.4,'805449')
 box(x-1.,3.196,z,2.45,.24,6.1,cream)
 box(x-2.12,3.68,z,.26,.94,5.42,wine)
 sign(x-2.27,3.68,z,'女生公寓',.65,cream,-90)
 pad(x,z,.38,2.46,'b3a699',.066)

def residence(x,z,facing,name,*,girls=False,east=False):
 # Keep the court-side buildings inside their original boundary. The smaller
 # east house opens directly into the cross-section of the central corridor.
 half,axis=(10.7,5.) if east else ((25.5,19.6) if girls else (28.7,22.8))
 width=2*half
 plan.append([x,z,width,16.5])
 # The stair occupies the penultimate bay, shifted one room towards the centre.
 for side in (-1,1):
  switchback_stair(x+side*axis-1.7,z-facing*1.7,3.4,6.55,north=facing>0,mirror=side<0,enclosed=True,open_end=True)
 for j in range(5):
  y=.06+j*3.6
  box(x,y-.12,z,width,.24,3.4,'e1dbce',True)
  for side in (-1,1):
   if east and side<0:
    for t in [-1,1]:
     glazed_wall(x-half+.1,z+t*4.975,y,False,-1,6.55,1,opening=2.2)
     dorm_curtains(x-half+.1,z+t*4.975,y,-1,True)
    if j:glazed_wall(x-half+.1,z,y,False,-1,3.4,1,opening=2.1)
    else:west_lobby(x-half+.1,z)
   else:
    box(x+side*(half-.1),y+1.68,z,.2,3.36,16.5,'bf6b58',True)
    box(x+side*(half-.21),y+1.68,z,.025,3.36,16.5,'f4f0e6')
   box(x+side*(half-.1),y+3.48,z,.27,.24,16.5,'bf6b58')
   box(x,y+3.48,z+side*8.15,width,.24,.27,'bf6b58')
  for direction in (-1,1):
   outer=z+direction*8.15
   door=z+direction*1.7
   mid=z+direction*4.925
   if direction==facing:box(x,y-.12,z+direction*4.975,width,.24,6.55,'e1dbce',True)
   else:
    box(x,y-.12,z+direction*4.975,2*(axis-1.7),.24,6.55,'e1dbce',True)
    end=half-axis-1.7
    for side in (-1,1):box(x+side*(half-end/2),y-.12,z+direction*4.975,end,.24,6.55,'e1dbce',True)
   bays=[]
   for side in (-1,1):
    # Give the shared sanitary bay the same 6.6 m span at No. 103 and in the upper lobby.
    edges=[3.3,7.5,12.3,16.5] if j else [2.1,6.1,12.7,16.7]
    if east:
     edges=[2.2,6.6,half] if direction==facing else [3.3,6.7,half]
    elif direction==facing:
     edges+=([21.1] if girls else ([20.6,24.65] if j else [20.7,24.7]))+[half]
    else:
     edges=(edges[:3] if girls else edges)+[axis-1.7,axis+1.7,half]
    for a in edges[:-1]:
     X=x+side*a
     box(X,y+1.68,mid,.16,3.36,6.47,'f4f2e8',True)
     box(X,y+.48,mid,.175,.96,6.45,'ced9d3')
    for k,(left,right) in enumerate(zip(edges,edges[1:])):
     if direction!=facing and k==len(edges)-3:continue
     a,w=(left+right)/2,right-left
     number=(k+(4 if side>0 else 0))*2+(1 if direction<0 else 2) if k<4 else 17+(k-4)*4+(2 if side>0 else 0)+(1 if direction>0 else 0)
     bays.append((x+side*a,w,number,side))
   if not east and not j and direction==facing:dorm_entry(x,outer,direction,name)
   else:bays.append((x,edges[0]*2,25 if direction<0 else 26,0))
   for X,w,num,side in bays:
    if (east and num==25) or (not east and num==(25 if j else 3)):
     assert abs(w-6.6)<1e-6
     dorm_wc(X,z,y,j,direction,girls)
     continue
    glazed_wall(X,outer,y,True,direction,w,1,opening=2.2)
    if girls:dorm_curtains(X,outer,y,direction)
    for a in (-1,1):
     span=w/2-.64
     u=X+a*(.64+span/2)
     if east and side==-1 and a==-1 and abs(X-w/2-(x-half))<.001:
      u+=.125
      span-=.25
     box(u,y+1.68,door,span,3.36,.16,'f6f2e8',True)
     box(u,y+.475,door,span,.95,.18,'adc6c1')
     box(u,y+.076,door,span,.152,.21,'536775')
     box(X+a*.645,y+1.15,door,.086,2.3,.208,'764933')
     for t in (-1,1):hit(X+a*1.38,y+1.08,mid+t*1.16,1.07,2.16,2.04)
    # Glazed transom above the sliding door. Keep the door number on the jamb.
    box(X,y+3.17,door,1.28,.38,.16,'f6f2e8',True)
    panes.append([X,y+2.69,door,1.19,.53,.016])
    hit(X,y+2.68,door,1.28,.7,.08)
    for offset in (-.61,0,.61):box(X+offset,y+2.69,door,.052,.61,.15,'6b4433')
    for height in (2.41,2.96):box(X,y+height,door,1.28,.058,.16,'764933')
    box(X,y+2.29,door,1.38,.091,.21,'74472c')
    box(X,y+2.375,door-direction*.13,2.68,.07,.083,'54433a')
    box(X+.99,y+2.68,door-direction*.098,.79,.32,.05,'246467')
    sign(X+.99,y+2.68,door-direction*.132,str(100*(j+1)+num),.214,white,0 if direction<0 else 180)
    rooms.append([X-w/2,min(door,outer),X+w/2,max(door,outer),j,'八人间',[],direction])
    bunk_groups[(z,j,side,direction)].append([X,y,mid])
  for k in range(-int(half/4.35),int(half/4.35)+1):box(x+4.35*k,y+3.26,z,.24,.1,1.65,'fffde6')
  for t in (-1,1):pad(x,z+t*1.27,width-.32,.068,'9a8066',y+.008)
  for k in range(-int(half),int(half)+1):pad(x+k,z,.013,3.2,'c6bcaf',y+.005)
 box(x,17.895,z,width+.64,.33,17.14,cream,True)
 box(x,18.21,z,width,.3,16.5,'927570')
 pad(x,z,width-1,15.5,'88858a',18.37)
 for _ in range(80 if east else 160):pick(glass)

residence(112,-81,1,'女生公寓',girls=True,east=True)
building(115,-109,15,10,1,'配电房')
building(118,-60,8,6,1,'茶水房')
# 06. The north gate sits on the raised end of the road seen from the dorm junction.
def north_gate():
 x=82
 z0,z1=-98,-121
 y0,y1=.057,1.82
 road='777b80';iron='23393d';brass='e1b661';grit='a98473'
 stairs.append([x,18,z0,z1,y0,y1,False,True])
 def grade(z):return y0+(y1-y0)*min(1,max(0,(z0-z)/(z0-z1)))
 def band(X,w,c,offset=0.):
  a,b=X-w/2,X+w/2
  face([(a,y0+offset,z0),(b,y0+offset,z0),(b,y1+offset,z1),(a,y1+offset,z1)],c)
  pad(X,-123.98,w,6.02,c,y1+offset)
 band(x,18,road)
 box(x,y1/2-.008,-124,18,y1-.016,6,grit)
 hit(x,y1/2,-124,18,y1,6)
 for s in [-1,1]:
  band(x+7.141*s,3.714,'e7d7bd',.016)
  band(x+5.226*s,.143,white,.026)
  band(x+.188*s,.136,'ffca50',.026)
  pad(x+5.226*s,-89.4,.143,17.22,white,.047)
  pad(x+.188*s,-89.4,.136,17.22,'fedd71',.047)
  for j in range(16):
   z=z0-1.44*j
   pad(x+7.19*s,z,3.55,.04,'a3978a',grade(z)+.027)
  # Flush shoulders with exposed, sloping retaining faces below the pavement only.
  X=x+s*9
  face([(X,0,z0),(X,0,z1),(X,y1,z1),(X,y0,z0)][::s],grit,(s,0,0))
  # End piers, side walls, stone caps and the two iron leaves.
  box(x+s*7.254,2.367,-127,4.47,4.734,.952,'b1654f',True)
  box(x+s*7.254,4.829,-127,4.594,.204,1.131,cream)
  X=x+s*5.44
  box(X,3.204,-126.85,1.115,6.41,1.322,'974c3c',True)
  box(X,2.246,-126.85,1.32,.859,1.467,'615a54')
  box(X,6.391,-126.85,1.431,.194,1.605,cream)
  box(X,6.562,-126.85,1.148,.16,1.294,'8c4e41')
  box(X,4.319,-126.152,.736,2.429,.114,iron)
  for i,ch in enumerate('北门'):sign(X,4.773-i*.886,-126.056,ch,.679,'ffdd84',0,1)
  X=x+s*2.44
  box(X,y1/2,-127,4.88,y1,.941,grit,True)
  hit(X,3.825,-126.907,4.854,4.019,.299)
  box(X,2.53,-126.901,4.818,1.062,.149,iron)
  for k in [2.05,2.987,3.33,5.069]:box(X,k,-126.901,4.798,.116,.231,'435658')
  for k in range(4):
   box(x+s*(.609+1.19*k),2.517,-126.811,1.068,.688,.063,'415756')
   box(x+s*(.609+1.19*k),2.517,-126.772,.944,.577,.056,'24383b')
  def crest(t):return 5.476+.534*cos(t*pi/9.8)
  for k in range(23):
   t=.09+.212*k
   X=x+s*t
   top=crest(t)
   box(X,(top+3.1)/2,-126.9,.061 if 0<k<22 else .143,top-3.1,.1,iron)
   pipe((X,top,-126.9),(X,top+.18,-126.9),.102,brass,.002,5)
   if k<22:pipe((X,top-.067,-126.9),(X+s*.212,crest(t+.212)-.067,-126.9),.065,iron)
  box(x+s*.234,3.592,-126.724,.099,.643,.104,brass)
  for j in [1,2,3,4]:
   X=x+s*(j-.5)*1.19
   for a in [-1,1]:
    for b in [-1,1]:pipe((X+.51*a,4.23,-126.812),(X,4.23+.719*b,-126.812),.031,brass)
  # Break the height change down into successive wall panels to meet the flat boundary.
  for j in range(4):
   h=4.25-.398*j
   X=x+s*(10.978+3*j)
   box(X,h/2,-127,3.014,h,.984,'deb097',True)
   box(X,h+.07,-127,3.104,.148,1.109,cream)
   box(X+s*1.465,h/2,-127,.365,h+.29,1.131,'a9604a',True)
 # 连通封死北门中缝及北门高台两侧防翻越碰撞
 hit(x,5.2,-126.95,38.0,6.2,.6)
north_gate()

# 07. The two boys' dorms border a single, car-free forecourt.
def dorms():
 for z in [-110,-81]:
  residence(-32,z,1,'女生公寓',girls=True)
  z+=-1.25 if z==-110 else 1.25
  residence(28,z,1 if z==-111.25 else -1,'男生公寓 · 北楼' if z==-111.25 else '男生公寓 · 南楼')
  for j in range(5):
   for X in [8.2,14.5,22.9,33.1,41.5,47.8]:
    Z=z+(8.73 if z==-111.25 else -8.73)
    box(X,0.65+3.6*j,Z,.963,.64,.554,'ded4c2')
    pipe((X,0.65+3.6*j,Z-.312),(X,0.65+3.6*j,Z+.312),.233,'4e6372')
 pad(28,-95.5,57.4,15,'d5bea1',.039)
 pad(35,-95.5,72.3,4.47,'efdfc7',.047)
 pad(28,-95.5,7.12,14.77,'e8d7bb',.049)
 for s in [-1,1]:
  pad(35,-95.5+s*2.15,72.3,.137,'966450',.06)
  for X in [9,19,37,47]:
   Z=-95.5+3.768*s
   box(X,.282,Z,5.872,.53,1.376,'ba7056',True)
   box(X,.55,Z,5.953,.092,1.497,'e7cfab')
   hedge(X,Z,5.48,1.068)
  for X in [14,42]:
   lamp(X,-95.5+s*3.41)
   bench(X+1.05,-95.5+s*3.075-.32)
 for X in [6,21,36,49]:
  for s in [-1,1]:
   z=-95.5+s*5.62
   pad(X,z,1.37,.459,'727977',.055)
   for k in range(9):pad(X-.573+.141*k,z,.066,.406,'3a474b',.062)
 pad(76,-81,40,46,'8b9092',.024)
 for z in [-73,-89]:lamp(93,z)
 lamp(93,-94.5)
dorms()

# One enclosed yard, with the only opening on the lane to the north ramp.
def dorm_yard(back,gate,north,south):
 mid=(north+south)/2
 inward=1 if back>gate else -1
 brickwork='a95a49';iron='243844';rim='435662'
 def pier(x,z,gate=False):
  w,h=(.81,3.12) if gate else (.48,2.35)
  box(x,h/2,z,w,h,w,brickwork,True)
  box(x,.19,z,w+.08,.38,w+.08,'655450')
  box(x,h,z,w+.18,.13,w+.18,cream)
  box(x,h+.12,z,w,.12,w,'81473b')
  if gate:
   if inward>0:return
   pole(x,h+.19,z,.12,.21,iron)
   orb(x,h+.48,z,.237,.258,.237,'fff2c1',10,6)
 def wall(x,z,X,Z):
  along=x!=X
  length=hypot(X-x,Z-z)
  def panel(y,h,width,col,solid=False):
   box((x+X)/2,y,(z+Z)/2,length if along else width,h,width if along else length,col,solid)
  panel(1.09,2.18,.31,'e4c6a5',True)
  panel(.205,.41,.35,'805e54')
  panel(.447,.067,.37,'c28a70')
  panel(2.105,.155,.37,brickwork)
  panel(2.222,.09,.43,cream)
  n=ceil(length/5.4)
  for i in range(1,n):pier(x+(X-x)*i/n,z+(Z-z)*i/n)
 wall(back,north,back,south)
 for s,z in [(-1,north),(1,south)]:
  wall(back,z,gate,z)
  pier(back,z);pier(gate,z)
  wall(gate,z,gate,mid+s*3.4)
  pier(gate,mid+s*3.4,True)
  # Iron leaves are permanently open inwards, clear of the pedestrian lane.
  def at(t,y):return (gate+inward*.935*t,y,mid+s*(2.94-.355*t))
  def top(t):return 2.19+.31*sin(t*pi/5.8)
  for i in range(17):
   t=i*.18
   x,_,Z=at(t,0)
   h=top(t)
   pole(x,.1,Z,h-.1,.065 if i in (0,16) else .031,iron,6)
   pipe(at(t,h),at(t,h+.13),.061,'c6a461',.005,5)
   if i:pipe(at(t-.18,top(t-.18)-.075),at(t,h-.075),.048,iron)
   if i%2==1:hit(x,1.19,Z,.4,2.26,.22)
  for y in [.17,.45,1.81,2.02]:pipe(at(0,y),at(2.88,y),.055,rim)
  for i in range(8):
   t=.18+i*.36
   for a in (-1,1):
    for b in (-1,1):pipe(at(t+.16*a,1.915),at(t,1.915+b*.105),.017,'e0bb74',N=5)
  for y in [.39,1.85]:box(gate,y,mid+s*3,.15,.16,.3,iron)
  pipe(at(2.7,.94),at(2.7,1.26),.049,'ddb36b')
state_before_yard=R.getstate()
dorm_yard(-2,58,-122,-69)
dorm_yard(124.5,94.5,-93,-69)
# West-facing entry: brick piers, open iron leaves and a continuous paved walk.
pad(109.5,-81,29.85,23.8,'d6c5aa',.037)
pad(96.25,-81,10.35,4.85,'ede0c9',.049)
for side in (-1,1):
 pad(96.25,-81+side*2.35,10.35,.114,'95594b',.057)
 hedge(95.63,-81+side*7.88,.89,6.8)
 bench(98.6,-81+side*6.3)
 box(94.5,3.61,-81+side*3.4,.57,.91,.57,'a95a49')
 box(94.5,3.98,-81+side*3.4,.73,.14,.73,cream)
 for t in range(4):pad(98.3,-81+side*(3.25+t*.72),1.85,.58,'e7d4b9',.05)
box(94.5,4.50,-81,.36,.94,7.9,wine)
box(94.5,5.031,-81,.59,.132,8.24,cream)
sign(94.29,4.51,-81,'女生小院',.625,'ffe6b0',-90)
sign(94.71,4.51,-81,'女生小院',.625,'ffe6b0',90)
R.setstate(state_before_yard)



for x in [-61,59]:
 for z in [-119,-102,-87,-72,-57,-32,-19,6,20,35,56,72,90,106]:
  if x<0 and (z<=-63 or z>=67):continue
  if x>0 and z==56:continue
  if z in (-57,-32,-19):tree(x+(4.8 if x>0 else -.3),z,rand(5.7,8.1))
  if z in [-102,-57,6,35,72]:lamp(108 if x>0 and z==72 else x+(-3.42 if x>0 else 3.46),z)
# 03 and 04. View from the west of the plaza, with the iron gate in line with the path.
def west_boundary():
 x=-48
 for lo,hi in [(62.75,67.03),(71.97,115.92)]:
  length=hi-lo
  mid=(lo+hi)/2
  count=ceil(length/3.44)
  hit(x,1.28,mid,.268,2.56,length)
  box(x,.157,mid,.423,.314,length,'82635c')
  box(x,.33,mid,.477,.093,length,'e8cfa9')
  for y in [.481,1.94,2.138]:
   box(x,y,mid,.081,.084,length,'223b44')
  for j in range(count+1):
   z=lo+length*j/count
   box(x,1.29,z,.159,2.49,.159,'2a4445')
   box(x,2.48,z,.226,.093,.226,'bb995c')
  n=round(length/.212)
  for j in range(n):
   z=lo+length*(j+.5)/n
   box(x,1.343,z,.043,2.017,.043,'33434c')
   pipe((x,2.349,z),(x,2.48,z),.061,'2a3b44',.004,4)
 for s in [-1,1]:
  z=69.50+s*2.47
  box(x,1.51,z,.783,3.022,.78,'ac5d4b',True)
  box(x,.323,z,.872,.65,.872,'534c47')
  box(x,2.813,z,.869,.096,.871,cream)
  box(x,3.11,z,.957,.172,.947,cream)
  box(x,3.247,z,.836,.099,.834,'8b5548')
  pole(x,3.29,z,.168,.148,navy)
  orb(x,3.605,z,.231,.231,.231,'fff8ca',10,7)
  for side in [-1,1]:
   X=x+.417*side
   box(X,1.751,z,.066,1.818,.562,'1a4547')
   for k,ch in enumerate('志远楼'):sign(X+side*.054,2.242-k*.495,z,ch,.4,'ffdf95',90*side,1)
 # Single leaf fixed open, parked on the north edge, away from the walking line.
 for y in [.213,.455,1.846,2.112]:box(-50, y,67.55,3.99,.089,.079,'183c42')
 for j in range(19):box(-48.06-j*.215,1.17,67.55,.061,2.17,.058,'234047')
 box(-51.943,1.18,67.562,.127,2.24,.108,'143741')
 hit(-50,1.16,67.55,3.95,2.26,.127)
 pad(-48,69.51,1.5,3.776,'b4a89b',.05)
 # Continuous T junction and squared stone avenue. Stop the lane stripes before the turn.
 pad(-53.5,69.5,23,4,'e0cdb2',.041)
 pad(-63,79.75,5,24.5,'e0cdb2',.042)
 pad(-74,90,22,4,'e0cdb2',.042)
 pad(-81,95.25,5,6.5,'e0cdb2',.042)
 for z in (67.76,71.24):pad(-51.38,z,18.24,.12,'ab8b69',.052)
 for x,a,b in [(-65.25,67.75,88.25),(-60.75,71.25,91.75)]:
  pad(x,(a+b)/2,.12,b-a,'ab8b69',.052)
 for z,a,b in [(88.25,-84.75,-65.25),(91.75,-78.75,-60.75),(91.75,-84.75,-83.25)]:
  pad((a+b)/2,z,b-a,.12,'ab8b69',.052)
 for x in (-83.25,-78.75):pad(x,95.05,.12,6.6,'ab8b69',.052)
 pad(-84.75,90,.12,3.62,'ab8b69',.052)

def east_services(j):
 # Looking south from the gallery: stairs on the left, water in the middle, WC on the right.
 y=3.6*j+.06
 tile='f5f3e9'; steel='637888'; mint='76b5ad'; ink='245a62'
 def B(x,h,z,w,t,d,c,solid=False):box(x,y+h,z,w,t,d,c,solid)
 B(-65,-.125,108.5,6,.25,10,'d6e1dc',True)
 B(-65,3.414,108.5,6,.13,10,tile,True)
 for x in (-64.5,-62):
  B(x,1.7,108.5,.16,3.4,10,tile,True)
  B(x,.53,108.5,.18,1.06,10,'bdd7d2')
  B(x,.09,108.5,.19,.18,10,steel)
 for i in range(1,12):B(-68+i*.5,.002,108.5,.012,.004,9.88,'a1bbb9')
 for i in range(1,20):B(-65,.002,103.5+i*.5,5.94,.004,.012,'a1bbb9')
 for x,w,name,c in [(-66.25,3.5,'卫生间',ink),(-63.25,2.5,'饮水间','256089')]:
  glazed_wall(x,113.4,y,True,1,w,1,privacy=True,opening=w-.62)
  for side in (-1,1):
   B(x+side*(w+1.48)/4,1.68,103.6,(w-1.48)/2,3.36,.2,tile,True)
   B(x+side*.738,1.22,103.58,.074,2.44,.28,c,True)
   B(x+side*(w+1.48)/4,.45,103.48,(w-1.48)/2,.9,.07,'bdd7d2')
  B(x,2.88,103.59,1.55,.96,.22,tile,True)
  B(x,2.42,103.55,1.56,.096,.3,c)
  B(x,2.93,103.39,1.98,.54,.116,c)
  sign(x,y+2.93,103.317,name,.325,white,180)
  for z in (105,108.3,111.6):B(x,3.29,z,.38,.09,1.46,'ffffe4')
 # Screen, mirror, twin basins and two enclosed cubicles with sliding doors.
 B(-66.89,1.1,105.93,2.15,2.2,.13,mint,True)
 B(-66.89,2.21,105.93,2.22,.06,.16,ink)
 B(-67.88,1.7,108.4,.08,1.13,3.08,steel)
 B(-67.825,1.7,108.4,.04,1.04,2.99,'a9d5df')
 B(-67.55,.79,108.4,.8,.16,3.14,tile,True)
 for z in (107.68,109.12):
  B(-67.57,.38,z,.38,.76,.52,'c3d3cf',True)
  B(-67.53,.88,z,.55,.035,.85,steel)
  B(-67.52,.90,z,.49,.03,.78,'bce3e9')
  B(-67.78,1,z,.065,.34,.066,steel)
  B(-67.66,1.15,z,.28,.067,.069,steel)
  B(-67.53,1.1,z,.063,.14,.064,steel)
 B(-66.25,1.09,111.99,.094,2.18,2.72,ink,True)
 for x,side in [(-67.08,-1),(-65.42,1)]:
  B(x+side*.53,1.06,110.62,.58,2.12,.11,mint,True)
  B(x,2.18,110.62,1.67,.12,.16,ink)
  B(x,.06,111.98,.66,.1,1.14,white)
  B(x,.112,111.98,.33,.01,.92,steel)
  B(x,1.07,113.06,.58,.57,.31,white)
  B(x,.54,113.06,.087,.94,.085,steel)
 # Refill stations on the side wall. The low trough drains into a slatted grate.
 for z in (106.7,110.35):
  B(-62.48,.45,z,.72,.90,2.86,'7992a3',True)
  B(-62.46,1.25,z,.35,1.06,2.85,'c8d9e0')
  B(-62.73,1.75,z,.54,.36,2.92,'215d82')
  B(-62.73,1.96,z,.57,.075,2.97,'d5e8eb')
  B(-62.65,.92,z,.56,.07,2.86,'2c4555')
  for k in range(24):B(-62.7,.966,z-1.32+k*.115,.44,.018,.027,'c1d5dd')
  for k,c in [(-.9,'62cfff'),(0,'68d293'),(.9,'fa8561')]:
   B(-63.01,1.76,z+k,.04,.105,.26,c)
   B(-62.81,1.48,z+k,.35,.09,.093,steel)
   B(-62.96,1.416,z+k,.085,.2,.084,steel)
   B(-62.96,1.32,z+k,.095,.055,.094,c)
  sign(-63.032,y+1.745,z,'饮用水',.116,white,-90)

def zhiyuan():
 # North facing facade seen from the alley south of the meeting hall.
 plan.append([-89,106,62,15])
 plaster='f5e2c4';outer='bf705b';steel='53666f'
 for s in [-1,1]:
  box(-89+s*30.86,7.2,106,.28,14.4,15,outer,True)
  for j in range(4):
   box(-89+s*31,2+j*3.6,101.17,.112,2.06,2.37,cream)
   box(-89+s*31.064,2+j*3.6,101.17,.047,1.88,2.19,'497e92')
 for x,w in [(-101,6),(-60.1,3.8)]:box(x,7.2,113.37,w,14.4,.26,outer,True)
 box(-89,14.58,106,62.66,.395,15.55,cream,True)
 pad(-89,106,61.78,14.82,'907a6f',14.783)
 for j in range(4):
  y=3.6*j
  if j:
   box(-89,y-.101,101.1,62,.305,5.22,plaster,True)
   for lo,hi in [(-120,-107),(-104,-58)]:
    box((lo+hi)/2,y+1.79,98.705,hi-lo,3.6,.398,outer,True)
  else:
   pad(-89,101.03,61.88,5.17,'eddcbf',.071)
   pad(-89,99.13,61.86,.135,'a18257',.079)
   pad(-89,103,61.86,.135,'a18257',.079)
   for x in (-115,-109,-101,-97,-91,-85,-79,-73,-67,-61):
    box(x,1.77,98.75,.43,3.54,.45,outer,True)
    box(x,.21,98.75,.54,.42,.55,'8d766b')
    box(x,3.24,98.75,.64,.35,.63,cream)
  box(-89,y+3.494,98.408,62.21,.192,.332,'ad6152')
  for i in range(15):
   x=-117+i*4
   if j and x>=-101:
    window(x,y+1.97,98.495,2.73,1.895,-1,3)
    box(x,y+1.97,98.947,2.94,2.067,.085,plaster)
    box(x,y+1.97,99.014,2.69,1.83,.039,'7eb5c9')
    box(x,y+2.33,99.038,2.71,.055,.035,white)
    for k in [-.45,.45]:box(x+k,y+1.97,99.04,.049,1.86,.035,white)
   if x==-101:window(x,y+1.97,113.501,2.65,1.97)
   if i%2==1:box(x,y+3.287,101.12,2.86,.107,.283,'fffcd6')
  # Three full classrooms between and beside the two stairwells.
  for n,(lo,hi) in enumerate([(-119.7,-104),(-98,-83),(-83,-68)]):
   school_class(lo,103.5,j,hi-lo,103+100*j+n,'志远楼教室',2)
  east_services(j)
  for x,w in [(-101,6),(-60.1,3.8)]:
   box(x,y+2.925,103.607,w-.11,.624,.299,'286361')
   sign(x,y+2.94,103.4,'楼 梯　 /　'+str(j+1)+' F',.38,white,180)
   box(x,y+1.715,113.19,w-.52,2.29,.18,'97bcc3')
   if x>-70:window(x,y+1.97,113.501,w-.7,1.97)
   for k in range(-2,3):box(x+k*(w-.6)/5,y+1.715,113.051,.094,2.27,.09,cream)
   box(x,y-.073,104.35,w,.252,1.36,'d7c8ad',j>0)
   if j==3:
    box(x+w*.25,y+.581,105.024,w*.5,1.164,.109,steel,True)
    box(x+w*.25,y+1.18,105.024,w*.5,.091,.144,wood)
    continue
   switchback(x,y+.053,w)
 # Recessed west stair and north link to the adjoining classroom wing.
 plan.append([-112,95.5,16,6])
 box(-119.75,7.2,95.5,.5,14.4,6,outer,True)
 box(-112,14.58,95.5,16.6,.395,6.13,cream,True)
 box(-112,14.82,95.5,16,.17,6,'927570')
 box(-115.75,7.2,98.49,8.5,14.4,.16,plaster,True)
 box(-116,7.2,92.5,8,14.4,.16,plaster,True)
 switchback_stair(-112,92.5,6,7.5,west=True,enclosed=True,open_end=True,floors=4)
 for j in range(4):
  y=j*3.6
  box(-108,y-.066,95.5,8,.252,6,'e1ddd4',True)
  box(-104.08,y+3.45,95.5,.35,.3,6.02,outer)
  box(-108,y+3.35,95.5,2.1,.08,.32,'fff9db')
  if j:glazed_wall(-104.1,95.5,y,False,1,6,2,facade=outer,opening=2.1)

def west_classrooms():
 plan.append([-112,77.5,21.3,30])
 box(-112,14.58,77.5,21.9,.395,30.1,cream,True)
 pad(-112,77.5,21.3,30,'927570',14.79)
 for j in range(4):
  y=3.6*j
  for side in (-1,1):
   school_class(-112+side*1.65,62.5,j,30,101+100*j+(side==1),'志远楼教室',side)
   box(-112+side*10.56,y+3.46,77.5,.39,.28,30,brick)
  box(-112,y-.06,77.5,3.3,.24,30,'e6daca',True)
  glazed_wall(-112,62.61,y,True,-1,3.3,1)
  for z in range(65,93,4):box(-112,y+3.34,z,.32,.08,1.42,'fffbd9')
  box(-112,y+3.46,62.56,21.3,.28,.36,brick)
  for x in [-118.15,-105.85]:
   box(x,y+1.8,62.48,9,3.6,.09,brick)
   box(x,y+1.8,92.53,9,3.6,.08,brick)
  # The return wall beside the stair narrows only at the very end of the gallery.
  box(-109.3,y+1.8,92.59,2.1,3.6,.1,'f2e8d5',True)

def switchback(x,y,w):
 # One staircase, ascending on the east flight and returning on the west flight.
 box(x,y+1.665,111.486,w,.27,3.474,'d7c8ad',True)
 for k in [0,1]:
  X=x+w*(.25-.5*k)
  a,b=(105,109.8) if k==0 else (109.8,105)
  Y=y+k*1.8
  stairs.append([X,w/2-.011,a,b,Y,Y+1.8])
  for n in range(12):
   Z=a+(b-a)*(n+.5)/12
   H=Y+.15*(n+1)
   box(X,H-.151,Z,w/2-.011,.302,.403,'c0b7aa')
   box(X,H-.009,Z,w/2-.02,.02,.394,'eadbc5')
   box(X,H+.003,Z+(.168 if k else -.168),w/2-.026,.011,.045,'595a51')
   if n%2==0:pole(x,H-.02,Z,1.001,.035,'6a7178')
  pipe((x,Y+.98,a),(x,Y+2.78,b),.061,wood)
 box(x,y+1.79,107.4,.083,3.58,4.753,'d9c8ac',True)

west_boundary()
zhiyuan()


west_classrooms()
building(-83,75,25,13,2,'会议大厅',blank_west=True)
building(-85,54,31,15,3,'实 验 楼')
phone_booths(75,-95.82,8,1.55,west=True)
building(-115,53,22,12,4,'教师公寓','d59a7c')
building(91,35,40,14,3,'敬 业 楼')
building(111,52,12,20,2,'医 务 室')
sign(111,6.1,62.28,'✚',1.3,red)
# Duxing Hall. Looking through the secondary gate, u runs right and v runs straight
# towards the screen. The whole gate-to-courtyard axis is at z=66.525.
# The plaza-facing windows stop at the south edge of the grade office.
OFFICE_END=78.30
def duxing():
 Z=66.525
 basecol='504f52';blueboard='1e547b';terr='c87b67';sand='f6e8d5';rail='a9babd';dark='314459';ledge='bb6758'
 def B(u,y,v,w,h,d,c,solid=False):box(53+v,y,Z+u,d,h,w,c,solid)
 def P(u,v,w,d,c,y):pad(53+v,Z+u,d,w,c,y)
 def L(u,y,v,s,size=.55,c=cream,r=0):sign(53+v,y,Z+u,s,size,c,r-90)
 def pane(u,y,v,w,h,s,bars=3):
  B(u,y,v,w+.166,h+.166,.118,sand)
  B(u,y,v+s*.071,w,h,.045,'325264')
  B(u,y+h*.21,v+s*.111,w,.058,.044,rail)
  for i in range(1,bars):B(u+w*(i/bars-.5),y,v+s*.11,.06,h,.05,rail)
 # Aerial 00:38–00:40. The west forecourt is open north to the cross-campus drive.
 P(12.8,-7.63,71.38,15.32,'cb977f',.057)
 P(-19.18,-7.63,6.62,15.28,'c4ac95',.058)
 for j in range(-5,16):
  P(.3+j*3.08,-7.63,.095,15.28,'e6bf9e',.066)
 for j in range(6):
  P(16.24,-j*3.02-.14,63.56,.043,'bd896f',.064)
 P(0,5,9.12,10.4,'d4b293',.07)
 # South gate centreline. Only the two short returns join the perimeter wall.
 end=115-Z
 for x in (37.6,53):
  box(x,1.17,115.58,.48,2.34,1.14,'a84f42',True)
  box(x,2.38,115.58,.55,.12,1.16,sand)
 # Masonry base and iron rail on the south end, with a blue translucent-roofed shelter beyond.
 B(end,.31,-7.72,.38,.62,15.57,'a35849')
 B(end,.651,-7.72,.44,.084,15.58,'ebccac')
 hit(45.3,1.19,Z+end,15.54,2.38,.42)
 for j in range(6):
  v=-15.23+j*3
  B(end,1.18,v,.52,2.36,.48,'a84f42')
  B(end,2.375,v,.62,.104,.56,sand)
  if j==5:break
  for h in [.81,1.96,2.14]:B(end,h,v+1.5,.082,.069,2.61,'34485a')
  for i in range(12):
   V=v+.337+i*.21
   B(end,1.491,V,.048,1.584,.048,'36455a')
   B(end,2.291,V,.075,.09,.075,'be9056')
 # Move the canopy to the perimeter. Span the paved area without interior columns.
 for x in (38.13,52.52):
  for z in (110.98,114.48):
   pole(x,0,z,3.16,.094,'34718a')
   hit(x,1.58,z,.19,3.16,.19)
   pipe((x,2.25,z),(x+(.94 if x<45 else -.94),3.02,z),.065,'34718a')
 for z in (110.89,114.56):
  box(45.32,3.01,z,14.76,.215,.15,'285875')
 box(45.32,3.18,112.73,15.04,.126,4.12,'2f83a2')
 for j in range(16):box(38.02+j*.97,3.26,112.73,.047,.069,4.12,'88c8d5')
 P(0,25,28,30,'c38e78',.061)
 P(0,25,17.3,19.7,'e8be8b',.066)
 P(0,25,14.5,16.9,'cb9178',.072)
 for s in [-1,1]:
  P(9.03*s,25,.14,20.81,'edc68e',.08)
  P(0,25+s*10.35,18.1,.14,'edc68e',.08)
  for t in [-1,1]:
   P(7.34*s,25+t*8.64,.63,.64,'55565c',.087)
   for j in range(7):P(7.34*s-.26+j*.085,25+t*8.64,.03,.58,'a89882',.09)
 # The west wing continues along the new forecourt to the gate line.
 south_length=end-4.32
 south_mid=(end+4.32)/2
 # The entry is two storeys high on the plaza side. The classroom wing continues
 # over the inner end of the passage. Only the courtyard is open to the sky.
 plan.extend([[58,Z-13.16,10,17.68],[58,Z+south_mid,10,south_length],[98,Z,10,44],[78,Z-18,30,8],[78,Z+18,30,8]])
 for s in [-1,1]:
  mid,length=(south_mid,south_length) if s>0 else (-13.16,17.68)
  B(mid,.36,-.014,length,.59,.1,basecol)
  B(s*4.31,3.48,5,.115,6.96,9.86,'cd8e75')
  B(s*4.30,.28,5,.14,.56,9.99,basecol)
  for v in [.20,4.19,9.75]:B(s*4.32,3.44,v,.4,6.86,.46,'a85f53',True)
  for j in range(5):
   y=3.6*j
   B(s*4.52,y+1.88,-.038,.38,3.49,.17,'644448')
   sill_end=OFFICE_END-Z if s>0 else 14.545
   sill_mid=s*(4.035+sill_end)/2
   B(sill_mid,y+.668,-.13,sill_end-4.035,.095,.21,'ebcfbd')
   B(sill_mid,y+.52,-.105,sill_end-4.035,.068,.16,'b58472')

  B(s*13.25,18.61,5.6,8.06,1.21,7.2,'ae6759')
  B(s*13.25,19.24,5.6,8.43,.17,7.45,sand)
  B(s*9.72,.46,-.55,1.11,.86,.56,'eae7d7',True)
  for n in range(6):B(s*9.72,.226+.095*n,-.852,.82,.045,.041,'576375')
 # Solid rear section and classroom windows behind the recessed front galleries.

 B(0,5.08,8.11,8.64,3.61,3.78,terr,True)
 for s in [-1,1]:
  pane(2.02*s,5.5,6.196,3.28,1.89,-1,4)
 for j in range(2,5):
  y=j*3.6
  B(0,y-.155,1.153,8.69,.342,2.37,sand,True)
  B(0,y+.303,.091,8.72,1.39,.277,'bc675a',True)
  B(0,y+1.036,.092,8.72,.075,.153,rail)
  for s in [-1,1]:
   B(s*4.19,y+1.85,.114,.34,3.6,.36,sand if j==4 else 'b66154')
 B(0,6.82,3.12,8.5,.13,6.21,sand)
 B(0,6.661,.047,8.78,.493,.425,'bc675a')
 B(0,3.263,8.12,8.57,.12,3.794,sand)
 for v in [1.63,4.76,7.61,9.44]:
  Y=6.714 if v<6 else 3.173
  B(0,Y,v,8.45,.147,.235,'ddc6ae')
  B(0,Y-.084,v,2.05,.049,.154,'ffffdb')
 B(0,17.96,.005,30.13,.4,.35,sand)
 B((end-22)/2,18.35,5,end+22.34,.67,10.31,'ab5f53')
 B((end-22)/2,18.699,5,end+22.38,.093,10.36,sand)
 # Continuous sill bands below the real windows.
 for j in range(5):
  y=j*3.6
  B((22+end)/2,y+.66,10.05,end-22,.17,.18,ledge)
  B(end,y+.66,5,.18,.17,10,ledge)
 for u in [-3.21,-1.07,1.07,3.21]:B(u,19.47,.65,.063,1.68,.072,'4a5360')
 for y in [18.94,19.91]:B(0,y,.63,8.52,.052,.067,'51535c')
 L(0,19.56,.541,'笃  行  楼',1.74,'482f35')
 B(0,18.16,45,44.34,.32,10.31,sand)
 # South wing and northern stairwell.
 B(-21.88,9,25,.24,18,7,sand,True)
 for s in [-1,1]:
  B(18*s,18.15,25,8.23,.31,30.21,sand)
  for j in range(5):
   y=j*3.6
   B(22*s,y+.66,30 if s>0 else 25,.18,.17,40 if s>0 else 50,ledge)
   # End walls behind blackboards carry brick facing, never painted glass.
   for v in ([45] if s>0 else [5,45]):
    B(s*22.012,y+1.79,v,.044,3.57,10,terr)
    for offset in [-4.68,0,4.68]:B(s*22.073,y+1.79,v+offset,.126,3.57,.24,ledge)
 # Switchback stair flights share collision geometry with the visible treads.
 for j in range(5):
  y=j*3.6+.06
  B(-14.75,y-.144,25,1.5,.29,7,stone,j>0)
  L(-14.9,y+1.65,21.62,str(j+1)+' F',.61,navy,180)
  B(-18.5,y+1.52,21.6,4,.074,.14,rail)
  if j==4:
   # Leave headroom over the final switchback. Guard the unused side at the exit.
   B(-15.44,y+.55,23.22,.095,1.1,3.42,rail,True)
   B(-15.44,y+1.117,23.22,.157,.078,3.47,wood)
   break
  B(-20.99,y+1.66,25,1.98,.28,7,stone,True)
  B(-21.73,y+2.4,25,.1,2.27,5.58,'91bdcc')
  for i in range(5):B(-21.62,y+2.4,25+(i-2)*1.136,.07,2.32,.07,white)
  for k in [0,1]:
   start=-15.5 if not k else -20
   end=-20 if not k else -15.5
   v=23.25+k*3.5;Y=y+k*1.8
   stairs.append([53+v,3.5,Z+start,Z+end,Y,Y+1.8])
   for n in range(12):
    u=start+(end-start)*(n+.5)/12
    h=Y+.15*(n+1)
    B(u,h-.151,v,.378,.302,3.48,'c0b8aa')
    B(u,h-.009,v,.367,.019,3.46,'f1dfc4')
    B(u+(.145 if not k else -.145),h+.002,v,.042,.012,3.46,'5d6266')
    if n%2==0:pole(78,h-.02,Z+u,.99,.031,rail)
   pipe((78,Y+.98,Z+start),(78,Y+2.78,Z+end),.05,wood)
 B(-17.75,8,25,4.5,16,.099,'cfc6af',True)
 # Courtyard galleries, continuous on all four sides, with open-air parapets.
 for j in range(5):
  y=j*3.6+.06
  for s in [-1,1]:
   v=25+13.5*s
   if j:
    B(0,y-.156,v,28,.31,3,sand,True)
    B(12.5*s,y-.156,25,3,.31,24,sand,True)
   else:
    P(0,v,28,3,'e6dcca',.083)
    P(s*12.5,25,3,24,'e6dcca',.083)
   for k in [-1,-.33333,.33333,1]:
    B(11*s,y+1.8,25+12*k,.41,3.6,.46,terr,j==0)
   for t in [-1,1]:B(t*3.84,y+1.8,25+s*12,.46,3.6,.43,terr,j==0)
   if j:
    B(s*11,y+.493,25,.23,.99,24.06,terr)
    hit(53+25,y+.58,Z+s*11,24.06,1.17,.23)
    B(0,y+.493,25+s*12,21.98,.99,.23,terr)
    hit(53+25+s*12,y+.58,Z, .23,1.17,21.98)
    B(11*s,y+1.17,25,.096,.055,24.09,rail)
    B(0,y+1.17,25+s*12,22.04,.055,.097,rail)
    for k in range(73):
     B(11*s,y+1.072,13+k/3,.029,.19,.027,rail)
     B(-11+k*22/72,y+1.072,25+s*12,.029,.19,.027,rail)
   B(11*s,y+3.33,25,.33,.22,24.12,ledge)
   B(0,y+3.33,25+s*12,22,.22,.335,ledge)
   for k in [-1,0,1]:
    B(12.34*s,y+3.233,25+k*7.9,.15,.055,2.13,white)
    B(k*7.56,y+3.233,25+s*13.42,2.08,.055,.15,white)
 for s in [-1,1]:
  B(s*12.5,17.93,25,3.06,.33,24.08,sand,True)
  B(0,17.93,25+s*13.5,28,.33,3.06,sand,True)
  for k in range(3):
   P(s*(10.48+k*.174),25,.161,22.6,'eee0c8',.086+.008*k)
   if s>0:
    P(0,36.44+k*.176,20.96,.164,'eee0c8',.086+.008*k)
   else:
    for t in [-1,1]:P(t*7.98,13.56-k*.176,5.1,.164,'eee0c8',.086+.008*k)
 # A framed LED screen, notice boards and the red banners in the reference photos.
 B(0,5.77,36.61,7.79,5.69,.43,'dde0db',True)
 B(0,5.77,36.36,7.35,5.35,.12,'22415a')
 L(0,6.17,36.22,'新开始  新征程',.92,cream,0)
 L(0,4.91,36.21,'新 郑 市 实 验 高 中',.43,gold)
 for u in [-3.61,3.61]:pole(89.63,0,Z+u,3.04,.11,navy)
 # Shallow platform with an accessible approach under the screen.
 for n in range(3):
  B(0,.079+n*.083,35.86,8.56-n*.22,.104,1.54-n*.29,'af9985')
 stairs.extend([[Z,8.12,88.09,88.38,.08,.297,True],[Z,8.12,89.34,89.63,.297,.08,True]])
 hit(88.86,.17,Z,.96,.254,8.12)
 for s,phrases in [(-1,['步入实高   奋斗未来','胸怀祖国   放眼世界','独立思考   勇于质疑']),(1,['专心高效   独立思考','积极主动   提前安排','作业自主   书写规范'])]:
  for j in range(1,5):
   for k in range(-1,2):
    if j in [2,4] and k!=0:continue
    B(s*10.84,3.6*j+.47,25+8*k,.136,1.10,7.43,'ba453e')
    L(10.73*s,3.6*j+.48,25+8*k,phrases[(j+k)%3],.486,'fff0c7',-90*s)
   if j in [1,3,4]:
    B(s*7.41,3.6*j+.47,36.829,6.69,1.11,.109,'b94239')
    L(s*7.41,3.6*j+.47,36.73,phrases[(j+1)%3],.454,'fff0c7')


# Room axes: a runs along the gallery, b goes inward from the doorway.
def teaching_room(j,side,x,z,length,depth,doors,kind='高一教室'):
 y=3.6*j+.06
 toilet=kind in ('男卫生间','女卫生间')
 vertical=side in ('E','W')
 direction=1 if side in ('E','S') else -1
 def point(a,b):
  return (x+direction*b,z+a) if vertical else (x+a,z+direction*b)
 def block(a,b,h,l,w,t,c,solid=False):
  X,Z=point(a,b)
  box(X,y+h,Z,w if vertical else l,t,l if vertical else w,c,solid)
 def obstacle(a,b,h,l,w,t):
  X,Z=point(a,b)
  hit(X,y+h,Z,w if vertical else l,t,l if vertical else w)
 def text(a,b,h,label,size,c=white,rot=None):
  X,Z=point(a,b)
  sign(X,y+h,Z,label,size,c,{'E':-90,'W':90,'S':180,'N':0}[side] if rot is None else rot)
 a0,b0=point(0,0);a1,b1=point(length,depth)
 rooms.append([min(a0,a1),min(b0,b1),max(a0,a1),max(b0,b1),j,kind,[[*point(a,-.96),*point(a,1.17)] for a in doors]])
 rail='a9babd';ivory='f2e8d5';frame='345166';blue='21557c'
 mid=length/2;d=depth/2
 block(mid,d,-.119,length,depth,.238,'e6dac5',True)
 block(mid,d,3.354,length-.02,depth-.02,.039,'f7f1db')
 glazed_wall(*point(mid,depth-.10),y,not vertical,direction,length,max(1,round(length/3.5)),privacy=toilet)
 for a in (.065,length-.065):
  block(a,d,1.68,.13,depth-.02,3.36,ivory,True)
  block(a,d,.135,.154,depth-.04,.27,'817875')
 # Doors and the glazed panels on the corridor side.
 start=0
 for a in doors+[length+.88]:
  span=a-.88-start
  if span>.01:
   u=start+span/2
   if span>2.1 and not toilet:
    glazed_wall(*point(u,.10),y,not vertical,-direction,span,1,outer=False)
   else:block(u,.10,1.68,span,.2,3.36,ivory,True)
   block(u,-.016,.137,span,.04,.274,frame)
  if a>length:break
  for t in (-1,1):block(a+t*.854,.086,1.29,.075,.31,2.58,frame)
  block(a,.1,2.97,1.76,.20,.78,ivory)
  block(a,.05,2.54,1.76,.31,.093,frame)
  block(a,-.071,2.9,1.78,.13,.429,blue)
  text(a,-.15,2.9,kind,.264)
  start=a+.88
 for i in range(max(2,round(length/3))):
  a=(i+.5)*length/max(2,round(length/3))
  for b in (depth*.28,depth*.72):block(a,b,3.29,.206,2.15,.084,'fffcdc')
 if toilet:
  # Mirror the two narrower rooms around the screen stair. Doors retain their old coordinates.
  def wc(a,b,h,l,w,r,c,solid=False):
   block(a if kind=='男卫生间' else length-a,b,h,l,w,r,c,solid)
  block(mid,d,.013,length-.28,depth-.45,.023,'b7d8d4')
  wc(1.18,2.51,1.06,2.09,.15,2.12,'68aaa7',True)
  wc(1.18,2.51,2.14,2.09,.18,.06,white)
  wc(4.10,4.41,1.77,.095,3.02,1.36,frame)
  wc(4.04,4.41,1.77,.05,2.90,1.23,'a8d9e0')
  wc(3.76,4.41,.77,.85,3.12,.17,white,True)
  for b in (3.38,4.41,5.44):
   wc(3.73,b,.864,.61,.87,.025,'569294')
   wc(3.73,b,.879,.50,.78,.013,'b1dadc')
   wc(4,b,.96,.064,.068,.27,rail)
   wc(3.89,b,1.09,.24,.07,.055,rail)
   wc(3.76,b,.39,.3,.4,.74,'e9efed')
  for k in range(3):
   a=.2+1.30*k
   wc(a,8.45,1.065,.078,2.55,2.13,'387881',True)
   wc(a+.65,7.18,1.094,1.22,.093,1.93,'6bb3af',True)
   wc(a+.65,7.18,2.11,1.3,.125,.105,frame)
   wc(a+1.06,7.104,1.17,.095,.073,.23,cream)
   wc(a+1.06,7.06,1.46,.104,.03,.08,'2d7656')
  return
 if kind=='年级办公室':
  # One shared workspace, no student seating.
  for a in (1.36,3.65,5.94):
   block(a,9.34,1.05,2.14,.67,2.1,wood,True)
   for i in range(3):
    block(a,8.985,.45+.65*i,2.03,.06,.573,'ecd4ac')
    block(a,8.93,.45+.65*i,.28,.05,.06,frame)
  for a in (2.26,5.27):
   for b in (3.14,6.38):
    block(a,b,.77,2.12,.95,.103,'a86843',True)
    block(a-.72,b,.37,.52,.88,.72,'71675b',True)
    block(a+.83,b,.37,.095,.88,.72,wood)
    block(a,b,.994,.08,.08,.38,frame)
    block(a,b,1.24,.96,.083,.54,'273747')
    block(a,b-.05,1.24,.89,.025,.46,'658faa')
    for i in range(4):block(a+.74,b,.84+i*.046,.424,.55,.046,cream if i%2 else '7295a4')
    block(a,b-1,.49,.64,.61,.12,frame,True)
    block(a,b-1.27,.85,.65,.11,.71,frame)
    block(a,b-1,.236,.13,.13,.47,rail)
  block(.176,4.82,1.93,.078,4.81,1.77,'327666')
  text(.226,4.82,2.49,'年 级 工 作 安 排',.28,cream,0)
  for k in range(5):block(.23,3.29+.752*k,1.75,.03,.56,.807,white)
  return
 teacher_station(block,obstacle,length,depth)
 # Standard high-one classroom: chalkboard, light strips, desks and paired stools.
 block(.194,d,1.83,.12,depth*.66,1.82,'35685e')
 block(.28,d,.9,.22,depth*.68,.062,'b99465')
 text(.27,d,1.9,'新开始   新征程',min(.76,depth*.074),'eee5af',0 if vertical else 90)
 block(.195,d,2.991,.085,1.18,.5,red)
 for k in range(5):block(.294,d-1+.48*k,.95,.041,.22,.034,white)
 rows=min(5,int((length-3.05)/1.55))
 spacing=min(1.62,(length-3.4)/rows)
 for i in range(rows):
  a=length/2+(i-(rows-1)/2)*spacing+.04
  for b in ([2.45,5.32,8.16] if depth>=9.8 else [2.48,depth-1.65]):
   block(a,b,.722,.66,1.8,.12,'5cadce')
   block(a,b,.794,.57,1.71,.04,'edc795')
   block(a,b,.489,.48,1.55,.35,'89a5af')
   for t in (-1,1):
    block(a,b+.73*t,.346,.49,.07,.69,'566775')
    block(a+.64,b+.46*t,.414,.42,.48,.1,'d2965c')
    block(a+.64,b+.46*t,.193,.28,.23,.39,stone)
   obstacle(a+.24,b,.405,1.155,1.8,.81)

def classroom():
 for _ in range(406):pick(glass)
 # Keep the unbroken plaza facade and close the former passage flush with the gallery.
 blank_depth=115-OFFICE_END
 blank_mid=OFFICE_END+blank_depth/2
 box(53.09,9,blank_mid,.22,18,blank_depth,'cf7867',True)
 # This volume is sealed on all five floors. No doors or windows into a void.
 box(58.1,9,(88.525+115)/2,9.8,18,115-88.525,'cf7867',True)
 corner=(OFFICE_END+80.525)/2
 box(58.1,9,corner,9.8,18,80.525-OFFICE_END,'f2e8d5',True)
 box(58.1,9,84.525,9.8,18,8,'f2e8d5',True)
 switchback_stair(63,80.525,5.6,8)
 switchback_stair(93,63.825,5.4,10,east=True)
 for j in range(5):
  h=3.6*j
  teaching_room(j,'E',93,44.525,15,10,[9.85,12.92])
  teaching_room(j,'E',93,59.525,4.3,10,[1.5],'男卫生间')
  teaching_room(j,'E',93,69.225,4.3,10,[2.8],'女卫生间')
  teaching_room(j,'E',93,73.525,15,10,[2.0,5.39])
  for x in (63,81.5):teaching_room(j,'N',x,52.525,11.5,8,[1.68,9.82])
  teaching_room(j,'S',78,80.525,15,8,[1.73,13.27])
  teaching_room(j,'S',68.6,80.525,9.4,8,[1.68,7.67])
  teaching_room(j,'W',63,44.525,17.68,10,[10.2,15.76])
  teaching_room(j,'W',63,70.845,OFFICE_END-70.845,10,[1.82,5.7],'高一教室' if j else '年级办公室')
  if j>=2:teaching_room(j,'W',63,62.205,8.64,7.72,[1.48,7.16])
  box(63.02,h+.197,corner,.04,.274,80.525-OFFICE_END,'345166')
  if j==1:box(62.91,5.34,66.525,.18,3.36,8.64,'f6e8d5',True)
duxing()
classroom()
# Blank end wall of Duxing at the eastern end of the double yellow lines.
phone_booths(58,44.13)



# Lotus pool (compact 18x24m) with north-south through bridges and centered six-sided pavilion
pad(42,-41,25,38,'83ab5e',.032)
pad(42,-41,20,26,'ebd5ab',.046)
pad(42,-41,18,24,'4eb5ba',.058)
# Pond edge collision boxes (keep north-south bridge axis x in [40.3,43.7] fully open!)
for x,z,w,d in [(35.95,-41,5.9,24),(48.05,-41,5.9,24)]:
 hit(x,1,z,w,2,d)
for s in (1,-1):
 for bx in (40.22,43.78):
  hit(bx,1.0,-41+s*8.15,.24,2.0,8.2)
 for i in range(14):
  t=i/13.0
  z=-41+s*(12.0-i*.62)
  y=.06+.38*t+.24*sin(t*pi)
  # Deck boards follow the walkable curve. The existing bridge colliders remain unchanged.
  box(42,y-.094,z,3.41,.13,.64,'87674e')
  for j in range(3):
   Z=z+(j-1)*.207
   box(42,y-.004,Z,3.395,.061,.198,('c19b71','bc946a','cfaa7f','c59c70')[(j+i)%4])
   for X in [40.53,43.47]:pole(X,y+.026,Z,.004,.019,'776454',6)
  for x in [40.37,43.63]:
   if i%2==0 or i==13:
    box(x,y+.502,z,.131,1.04,.131,'e2d4bd')
    box(x,y+.106,z,.22,.173,.22,'c4b398')
    box(x,y+1.02,z,.191,.071,.191,'dcc8a9')
    pipe((x,y+1.055,z),(x,y+1.16,z),.114,'e7dbc9',.035,8)
   if i>0:
    prev=(i-1)/13
    y0=.06+.38*prev+.24*sin(prev*pi)
    for h,r,c in [(.18,.042,'c7b291'),(.54,.032,'dac7a5'),(.92,.069,'e8d8b0')]:
     pipe((x,y+h,z),(x,y0+h,z+s*.62),r,c,N=8)
    for j in [1,3]:
     y1=y+(y0-y)*j/4
     pole(x,y1+.18,z+s*.62*j/4,.74,.022,'d8c6a2',6)
pole(42,.01,-41,.44,4.15,'d8bb99',12);hit(42,.22,-41,6.08,.44,6.08)
for i in range(6):
 def pt(t,r,y):return 42+r*cos(t*pi/3),y,-41+r*sin(t*pi/3)
 x,y,z=pt(i,3.29,.37);pole(x,y,z,3.39,.195,'b43829');hit(x,2,z,.38,4,.38)
 for h,H,r,c in [(.435,.21,.289,'ab9e89'),(.65,.076,.238,'6d4430'),(3.06,.064,.215,'da9b4b'),(3.16,.11,.247,'792e23')]:
  pole(x,h,z,H,r,c,16)
 for k in [-1,1]:
  pipe(pt(i,3.29,2.88),pt(i+.185*k,3.29,3.43),.079,'8d3525')
 pipe(pt(i,3.31,3.49),pt(i+1,3.31,3.49),.21,red)
 pipe(pt(i,3.31,3.31),pt(i+1,3.31,3.31),.043,'efbb65')
 if i not in (1,4):
  for h in [.73,1.27]:pipe(pt(i,3.3,h),pt(i+1,3.3,h),.082,wood)
  for j in range(9):
   a=pt(i,3.29,.47);b=pt(i+1,3.29,.47)
   pole(a[0]+(b[0]-a[0])*j/9,.45,a[2]+(b[2]-a[2])*j/9,.82,.04,red,6)
 for j in range(10):
  def roof(t,r,h):
   a=pt(i,r,h);b=pt(i+1,r,h)
   return a[0]+(b[0]-a[0])*t,h+abs(2*t-1)**3*.74*r/4.9,a[2]+(b[2]-a[2])*t
  for r,h,F,H in [(4.93,3.58,2.39,4.23),(2.39,4.23,1.07,5.25),(1.07,5.25,.07,6.34)]:
   A=roof(j/10,r,h);B=roof(j/10,F,H)
   face([A,B,roof((j+1)/10,F,H),roof((j+1)/10,r,h)],'853733')
   pipe(A,B,.093 if not j else .046,'e1a14d' if not j else 'af4f32',N=8)
   for k in range(1,1+ceil((r-F)*4)):
    t=k/(ceil((r-F)*4)+1)
    R0=r+(F-r)*t
    H0=h+(H-h)*t+.014
    pipe(roof(j/10,R0,H0),roof((j+1)/10,R0,H0),.022,'9d442e',N=5)
   if r>4:
    pipe(roof(j/10,r,h),roof((j+1)/10,r,h),.061,'cf733b',N=8)
    for k in range(2):
     tx,ty,tz=roof((j+k*.5)/10,r,h)
     pipe((tx,ty,tz),((tx-42)*1.026+42,ty-.035,(tz+41)*1.026-41),.057,'b85c33',N=8)
orb(42,6.52,-41,.23,.32,.23,gold)
for z in [-58.5,-23.5]:bench(37.2,z);lamp(47.2,z)

# Sports grounds, running lanes and six basketball courts.
def line(x,z,X,Z,width,c,y):
 l=hypot(X-x,Z-z) or 1;a=(Z-z)*width/l/2;b=(x-X)*width/l/2
 face([(x-a,y,z-b),(X-a,y,Z-b),(X+a,y,Z+b),(x+a,y,z+b)],c,(0,1,0))
def arc(x,z,r,lo,hi,y=.069,w=.115,c=white,n=44):
 for i in range(n):
  a=lo+(hi-lo)*i/n;b=lo+(hi-lo)*(i+1)/n
  line(x+cos(a)*r,z+sin(a)*r,x+cos(b)*r,z+sin(b)*r,w,c,y)
# Fixed perimeter. Compact track in the north, recreation strip at the south end.
X=-155;Z=-53
pad(-155.5,-42.59,91,166.18,'79ae66',.021)
def stadium(radius,color,y):
 for z in (-83,-23):oval(X,y,z,radius,radius,color,128)
 pad(X,Z,2*radius,60,color,y+.001)
# Short, adjacent strips keep straight and curved lanes above the distance-biased grass.
stadium(21.5,'579e59',.036)
def track_strip(inner,outer,y,c):
 for side in (-1,1):
  for k in range(15):
   pad(X+side*(inner+outer)/2,Z-28+4*k,outer-inner,4,c,y)
 for z,start in [(-83,pi),(-23,0)]:
  def point(k,r):
   a=start+k*pi/96
   return (X+r*cos(a),y,z+r*sin(a))
  for k in range(96):
   face([point(k,inner),point(k+1,inner),point(k+1,outer),point(k,outer)],c,(0,1,0))
for i in range(6):
 r=21.5+i*.95
 track_strip(r,r+.95,.044,'c32732' if i%2 else 'cd3037')
for i in range(7):
 r=21.5+i*.95
 track_strip(r-.048,r+.048,.057,'fffafa')
for i in range(6):
 pad(X+21.975+i*.95,-27,.91,.15,white,.061)
 pad(X-21.975-i*.95,-79+i*2,.91,.15,white,.061)
for i in range(16):pad(X,Z-35.625+i*4.75,38,4.75,'54ae66' if i%2 else '65bc72',.046)
for s in [-1,1]:
 pad(X+s*19,Z,.16,76,white,.064)
 pad(X,Z+s*38,38,.16,white,.064)
 pad(X,Z+s*27,26,.16,white,.064)
 pad(X,Z+s*33,14,.16,white,.064)
 for t in [-1,1]:
  pad(X+t*13,Z+s*32.5,.16,11,white,.064)
  pad(X+t*7,Z+s*35.5,.16,5,white,.064)
  pole(X+t*3.6,0,Z+s*38,2.52,.084,white)
  pipe((X+t*3.6,2.5,Z+s*38),(X+t*3.6,0,Z+s*39.5),.059,white)
 pipe((X-3.6,2.48,Z+s*38),(X+3.6,2.48,Z+s*38),.09,white)
 for i in range(22):
  x=X-3.5+i/3
  pipe((x,2.47,Z+s*38),(x,0,Z+s*39.5),.019,cream,N=4)
pad(X,Z,38,.15,white,.064);arc(X,Z,6.5,0,tau)
# Two rows of outdoor tables with painted rims, net tape and braced steel legs.
def ping_pong(x,z):
 pad(x,z,4.95,6.85,'559e94',.041)
 for side in (-1,1):
  pad(x+side*2.475,z,.044,6.85,cream,.048)
  pad(x,z+side*3.425,4.95,.044,cream,.048)
  box(x,.764,z+side*.686,1.525,.085,1.366,'22609d')
  pad(x+side*.749,z,.024,2.74,white,.81)
  pad(x,z+side*1.355,1.525,.025,white,.81)
  box(x,.696,z+side*.93,1.29,.085,.11,'183b57')
  for a in (-1,1):
   box(x+a*.556,.382,z+side*.93,.091,.68,.106,'183b57')
   box(x+a*.556,.087,z+side*.93,.17,.083,.22,'c3c7b6')
   pipe((x+a*.556,.21,z+side*.93),(x+a*.556,.684,z+side*.48),.029,'3996bc')
  box(x+side*.81,.843,z,.038,.278,.045,'183b57')
  box(x+side*.695,.694,z,.054,.087,2.65,'e1edf0')
 pad(x,z,.014,2.71,white,.811)
 for k in range(6):box(x,.818+k*.026,z,1.62,.009,.009,navy)
 for k in range(55):box(x-.81+k*.03,.887,z,.008,.15,.008,navy)
 box(x,.961,z,1.67,.023,.023,white)
 hit(x,.433,z,1.55,.794,2.74)
pad(-155,24.5,42,27,'437f76',.035)
for x in range(-170,-139,6):
 for z in table_rows:ping_pong(x,z)
pad(-109,-19,18,3.08,"d6c1a1",.053)
pad(-148,27,57,3.16,'d6c1a1',.052)
for s in (-1,1):pad(-148,27+s*1.48,57,.085,cream,.054)
# Southwest outdoor gym. Pull-up bars, parallel bars and climbing ladders.
def fitness(x,z):
 blue='14628b'; amber='ffbb39'
 def upright(a,b,h):
  pole(a,.045,b,h,.071,blue)
  pole(a,.048,b,.128,.172,'d2d7ca')
  pole(a,h,b,.10,.09,amber)
  hit(a,h/2,b,.18,h,.18)
 for i in range(4):
  a=x-4.5+i*3
  h=2.05+.18*min(i+1,3)
  upright(a,z,h)
  if i<3:pipe((a,h,z),(a+3,h,z),.04,amber)
 for a in (x-3,x+3):
  for b in (z+5,z+5.64):
   for side in (-1,1):upright(a+side*1.14,b,1.21)
   pipe((a-1.44,1.26,b),(a+1.44,1.26,b),.052,amber)
   hit(a,.69,b,2.88,1.21,.11)
 for a in (x-2.5,x+2.5):
  for b in (z+11,z+12.15):upright(a,b,2.32)
  for i in range(1,7):pipe((a,.32*i,z+11),(a,.32*i,z+12.15),.039,amber)
  hit(a,1.15,z+11.58,.15,2.3,1.15)
 for b in (z+11,z+12.15):pipe((x-2.5,2.38,b),(x+2.5,2.38,b),.06,blue)
 for i in range(13):
  a=x-2.4+i*.4
  pipe((a,2.38,z+11),(a,2.38,z+12.15),.04,amber)
pad(-187,27,16,21,'ba7458',.039)
fitness(-187,21)
for z in [-110,-80]:
 for x in [-101,-85,-69]:
  pad(x,z,15.82,29.7,'479d94',.041);pad(x,z,15,28,'d77c62',.049);pad(x,z,14.6,27.6,'5a9c92',.052)
  pad(x,z,14.65,.11,white,.07);arc(x,z,1.8,0,tau,.073)
  for s in [-1,1]:
   pad(x+s*7.3,z,.1,27.6,white,.07);pad(x,z+s*13.8,14.65,.1,white,.07)
   pad(x,z+s*10.97,4.9,5.56,'de8169',.061)
   arc(x,z+s*8.2,1.82,0,tau,.073)
   arc(x,z+s*12.3,6.4,pi if s>0 else 0,tau if s>0 else pi,.073)
   pole(x,0,z+s*14.3,3.5,.11,'1c5a5a')
   pipe((x,2.5,z+s*14.3),(x,3.5,z+s*12.88),.094,'1c5a5a')
   box(x,3.59,z+s*12.8,1.88,1.19,.09,white)
   box(x,3.59,z+s*12.74,1.71,1,.03,'80c7bc')
   arc(x,z+s*12.36,.28,0,tau,3.05,.057,'f14928',16)
# 05. A single green chain-link enclosure for six courts. The matching
# diamond wire pattern is shaded in land.gdshader at pixel resolution.
def sports_fences():
 green='116546'
 def run(x,z,X,Z):
  dx,dz=X-x,Z-z
  ln=hypot(dx,dz)
  hit((X+x)/2,1.78,(Z+z)/2,abs(dx)+.137,3.56,abs(dz)+.137)
  for j in range(ceil(ln/3.625)+1):
   t=j/ceil(ln/3.625)
   A,B=x+dx*t,z+dz*t
   pole(A,.012,B,3.65,.074,green,8)
   pole(A,.018,B,.243,.128,'c6c4ac',8)
   pole(A,3.658,B,.057,.086,'388457',8)
  for y in [.169,1.794,3.566]:
   box((x+X)/2,y,(z+Z)/2,abs(dx)+.071,.085,abs(dz)+.071,green)
  face([(x,.156,z),(X,.156,Z),(X,3.56,Z),(x,3.56,z)],'009a70')
 # The northeast corner opens onto the basketball courts.
 run(-201,-125.68,-110,-125.68)
 run(-201,-125.68,-201,40.5)
 run(-201,40.5,-110,40.5)
 run(-110,-63.91,-110,-20.54)
 run(-110,-17.46,-110,40.5)
 for side in (-1,1):
  z=-19+side*1.54
  box(-110,1.65,z,.24,3.3,.24,green,True)
  box(-110,3.34,z,.29,.095,.29,cream)
  # Both gate leaves are folded inward.
  for y in (.16,1.12,2.08):box(-110.78,y,z,1.47,.071,.071,green)
  for k in range(10):box(-110.16-k*.148,1.12,z,.038,1.93,.038,green)
  hit(-110.78,1.12,z,1.49,2.13,.08)
 box(-110,3.04,-19,.22,.58,3.24,green)
 sign(-109.87,3.04,-19,'运 动 场',.408,white,90)
 run(-110,-125.68,-59.97,-125.68)
 # A: the basketball courts open directly onto the field.
 run(-110,-63.91,-92.08,-63.91)
 run(-87.92,-63.91,-59.97,-63.91)
 run(-59.97,-125.68,-59.97,-82.05)
 run(-59.97,-77.95,-59.97,-63.91)
 box(-90,3.282,-63.91,4.29,.655,.162,green)
 sign(-90,3.292,-63.802,'篮  球  场',.468,white)
 box(-59.97,3.282,-80,.166,.655,4.23,green)
 sign(-59.861,3.292,-80,'篮  球  场',.468,white,90)
 for s in [-1,1]:
  pad(-90+s*1.926,-63.47,.124,3.74,'ffe9b7',.071)
  pad(-59.66,-80+s*1.916,3.74,.124,'ffe9b7',.071)
sports_fences()

# The sports-day rostrum faces west. The local horizontal axis follows the
# straight, increasing southward, so the north stand is on the viewer's left.
def rostrum():
 Z=-43
 base=1.62
 front=-122
 back=-112
 ivory='f8edda'; stonegray='c9c0b5';maroon='9a273a';red='c82938'
 metal='b6c9cb';steel='40596a';blue='235287';gap='897e77'
 def B(x,y,u,w,h,d,c,solid=False):
  box(x,y,Z+u,w,h,d,c,solid)
 def L(x,y,u,label,size,c=ivory):
  sign(x,y,Z+u,label,size,c,-90)
 def guard(x,u,y,xx,v,yy,n):
  for k in range(n+1):
   a=k/n
   pole(x+(xx-x)*a,y+(yy-y)*a,Z+u+(v-u)*a,.99,.035,metal)
  for h,r in ((.47,.026),(.98,.047)):
   pipe((x,y+h,Z+u),(xx,yy+h,Z+v),r,metal)
 # Jointed stone base, recessed openings and a continuous top course.
 B(-117,base/2,0,10,base,40,'e6daca',True)
 B(-117,1.55,0,10.16,.15,40.18,ivory)
 for s in (-1,1):
  B(-122.035,.15,s*12.5,.12,.26,14.94,'756a69')
  for i in range(10):
   u=s*(5.75+1.5*i)
   B(-122.047,.84,u,.095,1.21,1.477,'f2e9d9')
   for h in (.595,1.04):B(-122.101,h,u,.02,.016,1.48,'b5ada5')
  for i in range(4):
   u=s*(7.12+i*3.28)
   B(-122.11,.504,u,.072,.64,2.36,stonegray)
   B(-122.16,.485,u,.044,.542,2.21,'2c3842')
   for n in range(3):B(-122.19,.32+n*.147,u,.036,.022,2.2,'53626c')
  for t in (-1,1):
   B(-121.7,1.99,s*13.52+t*6.15,.16,.88,.113,metal)
  B(-121.74,2.03,s*13.52,.135,.774,12.74,red,True)
  L(-121.823,2.046,s*13.52,'新郑实验高中  2026 年春季运动会',.46)
 # Wide central staircase, edged with silver balusters.
 for n in range(10):
  h=base*(n+1)/10
  x=front-3.6+.36*(n+.5)
  B(x,h/2,0,.361,h,10,'c7b9af')
  B(x,h-.014,0,.365,.032,10,ivory)
  B(x-.147,h+.004,0,.039,.012,9.89,gap)
  if n%2==0:
   for s in (-1,1):pole(x,h-.1,Z+s*4.915,1.04,.026,metal)
 stairs.append([Z,10,front-3.6,front,.035,base,True])
 for s in (-1,1):
  guard(front-3.6,s*4.915,.09,front,s*4.915,base,10)
  for k in range(10):B(front-3.6+.36*(k+.5),.162*(k+1),s*4.915,.363,.19,.16,stonegray)
  hit(-123.8,1.35,Z+s*4.915,3.61,2.7,.125)
  guard(front,s*5,base,front,s*7.12,base,4)
  B(front,base+.41,s*6.04,.092,.82,2.14,'e9dfd1',True)
 # Flag mast and halyard, just in front of the main stairs.
 B(-125.72,.15,0,.93,.3,1.06,stonegray,True)
 B(-125.72,.356,0,.71,.112,.85,ivory)
 pole(-125.72,.41,Z,11.65,.082,metal)
 pole(-125.72,.41,Z,.96,.14,'87969e')
 pipe((-125.72,1.2,Z-.133),(-125.72,12.02,Z-.125),.009,'f4ead8')
 orb(-125.72,12.11,Z,.128,.136,.128,'dfb562',10,5)
 hit(-125.72,1.05,Z,.48,2.1,.48)
 # Seven broad coloured terraces on each wing, with a stepped aisle.
 for s,col,nose,side in [(-1,'edb32e','ffdc68','be8324'),(1,'2876be','58ace1','205d99')]:
  middle=13.58*s
  for k in range(7):
   x=-119.94+(k+.5)*.90
   h=base+.36*(k+1)
   B(x,(base+h)/2,s*14.49,.902,h-base,10.93,col)
   B(x,h-.026,s*14.49,.913,.054,10.93,nose)
   B(x-.451,h-.123,s*14.49,.022,.054,10.90,side)
   for j in range(2):
    H=h-.18*(1-j)
    B(x-.225+.45*j,(base+H)/2,s*8.15,.451,H-base+.012,1.78,ivory)
    B(x-.225+.45*j,H+.009,s*8.15,.455,.029,1.78,stonegray)
   B(x,(h+base)/2,s*19.965,.907,h-base+.28,.19,'b36755')
  stairs.append([Z+middle,12.8,-119.94,-113.64,base,base+2.52,True])
  B(-112.82,base+1.26,middle,1.64,2.52,12.83,stonegray,True)
  B(-112.82,base+2.52,middle,1.65,.028,12.83,ivory)
  guard(-112.14,s*7.24,4.14,-112.14,s*19.98,4.14,15)
  guard(-119.94,s*19.95,base+.18,-113.64,s*19.95,4.32,9)
  guard(-113.64,s*19.95,4.32,-112.14,s*19.95,4.14,2)
  hit(-112.14,3.4,Z+middle,.13,3.64,12.85)
  hit(-116,3.34,Z+s*19.95,8,3.52,.16)
  B(-120.91,2.014,s*19.95,2.07,.83,.125,ivory,True)
  # Brick cheek walls separate the stairs and the covered central bay.
  B(-116,2.971,s*7.054,8,2.7,.28,'a7584c',True)
  B(-116,4.355,s*7.054,8.04,.084,.34,ivory)
  guard(-119.93,s*7.054,4.39,-112.14,s*7.054,4.39,9)
 # Deep red stage, two-tone painted backdrop and a blue standing-seam roof.
 B(-116.05,1.715,0,7.89,.19,13.81,'973243')
 hit(-115.94,1.715,Z,7.67,.19,13.81)
 B(-116.05,1.812,0,7.89,.02,13.8,'be3c42')
 # The carpet runs smoothly over the lip of the low dais.
 stairs.append([Z,13.8,-120.83,-119.775,base,1.81,True])
 def carpet(u,v,col):
  face([(-120.83,1.629,Z+v),(-119.99,1.825,Z+v),(-119.99,1.825,Z+u),(-120.83,1.629,Z+u)],col,(-.227,.974,0))
 carpet(-6.9,6.9,'b73541')
 for s in (-1,1):
  face([(-120.83,1.62,Z+s*6.9),(-119.99,1.826,Z+s*6.9),(-119.99,1.62,Z+s*6.9)],'973243',(0,0,s))
 B(-112.28,4.30,0,.45,5.55,13.98,'682638',True)
 B(-112.54,4.41,0,.11,4.92,13.45,'922435')
 B(-112.614,4.41,0,.054,4.65,13.19,'a02c3a')
 for h in (2.18,6.64):B(-112.66,h,0,.036,.041,13.01,'e1a859')
 for s in (-1,1):
  for x in (-119.48,-112.91):
   B(x,4.34,s*6.74,.435,5.48,.445,'733d43',True)
   B(x,4.34,s*6.74,.451,4.89,.455,'a95046')
   B(x,6.782,s*6.74,.618,.31,.62,ivory)
  B(-112.68,4.41,6.42*s,.047,4.45,.053,'e1a859')
  for k in range(3):
   pipe((-112.7,2.35+.14*k,Z+6.2*s),(-112.7,2.35+.14*k,Z+3.8*s),.026,'db8451')
  B(-119.46,5.94,s*6.27,.422,.81,.43,'233343')
  for h in (5.77,6.1):pipe((-119.68,h,Z+s*6.27),(-119.71,h,Z+s*6.27),.145,'0f202b')
 B(-116.13,7.13,0,8.98,.35,15.6,'813446',True)
 B(-120.62,7.07,0,.17,.79,15.78,maroon)
 B(-120.71,6.735,0,.04,.074,15.81,'edbf78')
 B(-116.13,7.52,0,9.24,.16,16,'245497')
 for i in range(22):B(-116.13,7.62,(i-10.5)*.739,9.22,.057,.055,'4787c8')
 for u in (-4.85,0,4.85):
  B(-116.1,6.90,u,8.72,.16,.131,'c68766')
  B(-116.8,6.78,u,2.14,.084,.205,'fff4c9')
 L(-112.744,5.65,0,'团结奉献做实高人',.916,'ffe6ac')
 L(-112.744,4.51,0,'继往开来奋进新时代',.916,'fff0c5')
 # Officials' desk with cloth, chairs, gooseneck microphones and a lectern.
 B(-116.95,2.26,0,.9,.88,7.04,'253b5d',True)
 B(-116.95,2.726,0,1.02,.091,7.18,'283456')
 B(-117.424,2.59,0,.04,.034,7.04,'d6b885')
 for u in (-2.72,-1.36,0,1.36,2.72):
  B(-115.95,2.10,u,.58,.59,.61,'65434a',True)
  B(-115.68,2.565,u,.107,.921,.651,'722e3b')
  B(-117.02,2.80,u,.19,.066,.127,'202939')
  pipe((-117.02,2.82,Z+u),(-116.89,3.093,Z+u),.018,navy)
  pipe((-116.89,3.093,Z+u),(-116.74,3.125,Z+u),.035,navy)
  B(-117.182,2.78,u-.34,.327,.019,.23,ivory)
 B(-118.7,2.346,-4.93,.62,1.04,1.05,'80382b',True)
 for h in (1.898,2.878):B(-118.7,h,-4.93,.822,.112,1.28,'a95136')
 B(-119.024,2.36,-4.93,.045,.87,.79,'97452e')
 for u in (-5.18,-4.68):
  pipe((-118.85,2.93,Z+u),(-118.64,3.32,Z+u),.022,navy)
  pipe((-118.64,3.32,Z+u),(-118.5,3.34,Z+u),.043,navy)
rostrum()

for z in range(-113,38,8):
 tree(-199,z,rand(6.1,9.3))
 if z%3==0 and abs(z+43)>22:lamp(-111,z);bench(-113,z)
for x,z in [(-39,17),(37,17),(-42,-18),(45,-18),(76,-15)]:
 bench(x,z);lamp(x+2,z)

# 博闻楼西侧空地三个校园户外健身器材（太极揉推器、三位扭腰器、双位太空漫步机）
def fitness_equipment():
 blue='2b6ea8';yel='f2b824';dark='3a4550'
 # 1. 太极揉推器（双手各抓一只圆转盘，位于 x=-32.2, z=-35.5）
 x,z=-32.2,-35.5
 pad(x,z,1.7,1.4,'c5baa8',.035)
 pole(x,0,z,1.42,.065,blue);pole(x,0,z,.14,.16,dark)
 box(x,1.32,z,.10,.10,1.08,blue)
 for s in (-1,1):
  wz=z+s*.42
  pipe((x-.18,1.32,wz),(x-.04,1.32,wz),.28,yel,.28,16)
  pipe((x-.20,1.32,wz),(x-.17,1.32,wz),.07,blue,.07,10)
  pipe((x-.27,1.48,wz),(x-.18,1.48,wz),.032,dark,.032,8)
 hit(x,.75,z,.7,1.5,1.3)

 # 2. 三位扭腰器（站上圆形小转盘扭腰，位于 x=-32.2, z=-40.5）
 x,z=-32.2,-40.5
 pad(x,z,2.1,2.1,'c5baa8',.035)
 pole(x,0,z,1.25,.075,blue);pole(x,0,z,.14,.18,dark)
 for k in range(3):
  a=k*tau/3+.3
  dx=cos(a);dz=sin(a)
  px=x+dx*.62;pz=z+dz*.62
  pipe((x,.12,z),(px,.12,pz),.045,blue)
  pole(px,0,pz,.20,.055,dark)
  pipe((px,.20,pz),(px,.26,pz),.26,yel,.26,14)
  pipe((x,1.08,z),(x+dx*.48,1.08,z+dz*.48),.034,blue)
  pipe((x+dx*.48,1.08,z+dz*.48),(x+dx*.48,1.22,z+dz*.48),.032,yel)
  box(x+dx*.48,1.22,z+dz*.48,.34 if abs(dz)>.5 else .06,.05,.06 if abs(dz)>.5 else .34,yel)
 hit(x,.65,z,1.6,1.3,1.6)

 # 3. 双位太空漫步机（站上去像滑冰一样前后滑摆，位于 x=-32.2, z=-45.5）
 x,z=-32.2,-45.5
 pad(x,z,1.9,2.2,'c5baa8',.035)
 for s in (-1,1):
  pole(x,0,z+s*.72,1.92,.06,blue)
  pole(x,0,z+s*.72,.14,.15,dark)
 box(x,1.90,z,.12,.11,1.56,blue)
 box(x-.38,1.12,z,.07,.07,1.46,yel)
 for s in (-1,1):
  pipe((x,1.12,z+s*.72),(x-.38,1.12,z+s*.72),.035,blue)
 for s in (-1,1):
  sz=z+s*.36
  for foot in (-1,1):
   fz=sz+foot*.14
   pipe((x,1.88,fz),(x+.04,.28,fz),.028,yel)
   box(x+.04,.24,fz,.34,.06,.14,dark)
 hit(x,.95,z,.9,1.9,1.7)

fitness_equipment()

# 运动场西北围墙外高大黄色塔式起重机（一竖一横经典桁架结构）
def tower_crane(x,z,H=50,arm=38,back=13,ang=-.32):
 yw='eab308';yd='c99304';dk='333b42';cab='e6ecf0';gl='4a7c9b'
 ca=cos(ang);sa=sin(ang)
 def P(u,y,v):return (x+u*ca-v*sa,y,z+u*sa+v*ca)
 # 1. 一竖：镂空黄色桁架主塔身（4根角柱 + 每3.2m横梁斜撑）
 w=1.15
 for sx in (-w,w):
  for sz in (-w,w):
   pipe(P(sx,0,sz),P(sx,H,sz),.14,yw,None,6)
 steps=int(H/3.2)
 for k in range(steps):
  y0=k*3.2;y1=(k+1)*3.2
  corners=[(-w,-w),(w,-w),(w,w),(-w,w)]
  for i in range(4):
   a=corners[i];b=corners[(i+1)%4]
   pipe(P(a[0],y1,a[1]),P(b[0],y1,b[1]),.075,yw,None,4)
   if k%2==0:
    pipe(P(a[0],y0,a[1]),P(b[0],y1,b[1]),.06,yd,None,4)
   else:
    pipe(P(b[0],y0,b[1]),P(a[0],y1,a[1]),.06,yd,None,4)
 # 2. 顶部驾驶室与尖顶塔帽
 box(*P(0,H+1.2,1.65),2.1,2.4,1.9,cab)
 box(*P(0,H+1.35,2.62),1.7,1.45,.08,gl)
 top=P(0,H+9.5,0)
 for sx in (-w,w):
  for sz in (-w,w):
   pipe(P(sx,H,sz),top,.11,yw,None,5)
 # 3. 一横：长水平黄色桁架起重臂 + 后平衡臂与混凝土配重块
 ay=H+1.6;ah=2.2;aw=0.95
 for side in (-aw,aw):
  pipe(P(-back,ay,side),P(arm,ay,side),.11,yw,None,5)
 pipe(P(-back,ay+ah,0),P(arm,ay+ah,0),.12,yw,None,5)
 for u in range(-int(back),int(arm),3):
  for side in (-aw,aw):
   pipe(P(u,ay,side),P(u,ay+ah,0),.06,yd,None,4)
   pipe(P(u,ay,side),P(u+3,ay+ah,0),.055,yw,None,4)
  pipe(P(u,ay,-aw),P(u,ay,aw),.06,yw,None,4)
 # 斜拉钢索
 pipe(top,P(arm*.62,ay+ah,0),.055,dk,None,4)
 pipe(top,P(-back*.85,ay+ah,0),.055,dk,None,4)
 # 后方混凝土配重块
 box(*P(-back+2.2,ay+1.0,0),4.2,2.4,2.2,'9ca3af')
 # 吊车小车 + 垂下钢丝绳 + 醒目黄黑大吊钩
 hu=arm*.72
 box(*P(hu,ay-.25,0),1.8,.45,2.0,dk)
 for off in (-.22,.22):
  pipe(P(hu,ay-.4,off),P(hu,ay-15.5,off),.035,dk,None,4)
 box(*P(hu,ay-16.2,0),.75,1.25,.55,yw)
 box(*P(hu,ay-16.2,0),.78,.32,.58,dk)
 pipe(P(hu,ay-16.8,0),P(hu,ay-18.0,0),.12,dk,None,5)

tower_crane(-236,-126,H=52,arm=40,back=14,ang=-.28)

# Surrounding city skyline
for i in range(56):
 x=rand(-280,220);z=rand(-253,-171) if i%2 else rand(179,260)
 if i%4 in [1,2]:x=rand(179,267) if i%2 else rand(-290,-240);z=rand(-200,190)
 h=rand(18,72)
 box(x,h/2,z,20,h,21,pick(['c4b3a3','a6aca9','bbb7ad','b0b7c2']))
 box(x,h+1,z,16,2,15,'a69d97')
 for j in range(2,int(h)-2,4):
  box(x,j,z,20.23,1.43,21.23,'738491')
for x,z,w,d in [(0,115,15,1.42),(-12,115,3.68,3.5),(12,115,3.68,3.5)]:
 for j in range(1,ceil(w/1.52)):
  box(x-w/2+j*1.52,1.5,z+d/2+.002,.011,2.52,.012,'6b4435')
for z in [-53.1,-28.9]:
 for i in range(36):
  x=pick([rand(33.4,39.2),rand(44.8,50.6)])
  pipe((x,.08,z),(x+rand(-.25,.25),rand(.3,.74),z+rand(-.24,.24)),.046,'589e54',.008,4)
round_beds=[]
# A small circular planter centred between the two walking lanes.
def entry_flowers(x,z):
 pole(x,.05,z,.31,1.04,'b3664e',40)
 pole(x,.36,z,.09,1.1,cream,40)
 pole(x,.45,z,.025,.96,'674639',40)
 round_beds.append([x,z,1.1,.45])
 for r,n,c in [(0,1,'ffbd2c'),(.37,8,'fff9cc'),(.78,16,'f05669')]:
  for i in range(n):
   a=i*tau/n
   X=x+r*cos(a);Z=z+r*sin(a);y=.92-r*.25
   orb(X,.54,Z,.235,y-.59,.235,'47854a')
   for k in range(5):
    t=k*tau/5
    orb(X+.082*cos(t),y,Z+.082*sin(t),.074,.042,.074,c,6,3)
   orb(X,y+.032,Z,.061,.05,.061,gold,6,3)
entry_flowers(-63,69.5)
# East washroom forecourt. Keep the restaurant axis and the tap apron open.
def east_garden():
 for x,z,h,pink in [(69.9,1.65,5.55,False),(75.15,5.65,5.2,True),(84.9,6.4,5.65,False),
                    (85.35,-1.9,5.45,False),(78.6,-6.3,5.2,True)]:
  tree(x,z,h,pink,lift=.82)
  # Flush stone edging around each trunk. Only the trunk has collision.
  for y,r,col in [(.032,.98,'ab9173'),(.041,.93,'e2cdae'),(.049,.795,'739c46'),(.057,.46,'896449')]:
   oval(x,y,z,r,r,col,16)
  for i in range(11):
   a=i*tau/11; r=rand(.49,.68)
   X=x+cos(a)*r;Z=z+sin(a)*r
   orb(X,.08,Z,.132,rand(.07,.15),.117,pick(['84b951','a6c84c','619549']),5,3,.08)
 # Round, low brick bed at the centre of the grove, with a stone coping.
 x,z=77.75,0.
 def rim(r):
  return [(x+r*cos(i*tau/48),z+r*sin(i*tau/48)) for i in range(48)]
 def band(r1,y1,r2,y2,col):
  inner=rim(r1);outer=rim(r2)
  for i,(X,Z) in enumerate(inner):
   A,B=inner[i-1];C,D=outer[i-1];E,F=outer[i]
   face([(A,y1,B),(C,y2,D),(E,y2,F),(X,y1,Z)],tint(col,.96 if (i//2)%2 else 1))
 band(1.96,.01,1.96,.093,'876558')
 band(1.93,.093,1.93,.34,'bf795f')
 band(1.93,.34,2,.37,'c49374')
 band(2,.37,2,.443,'efcdaa')
 band(2,.443,1.965,.479,'ffebce')
 band(1.965,.479,1.78,.479,'fae1c2')
 band(1.78,.479,1.78,.398,'aa8966')
 oval(x,.408,z,1.789,1.789,'66894b',48)
 for i in range(24):
  a=i*tau/24
  pipe((x+1.78*cos(a),.479,z+1.78*sin(a)),(x+1.968*cos(a),.479,z+1.968*sin(a)),.008,'ba997f',N=4)
 round_beds.append([x,z,2,.475])
 # Staggered rings of daisies, low at the edge and taller towards the middle.
 for ring,(r,n) in enumerate([(0,1),(.4,6),(.80,12),(1.19,18),(1.56,24)]):
  for i in range(n):
   a=(i+ring*.47)*tau/n
   X=x+r*cos(a);Z=z+r*sin(a)
   H=rand(.15,.235)+.217*(1-r/1.6)
   orb(X,.438,Z,.296,H,.296,pick(['50864c','6eaa48','438558','88b64a']),6,4,.09)
   color=['ffbc32','ff788a','fff6e2','ffbe45','ff7087'][ring]
   for k in range(2):
    a=rand(0,tau)
    X1=X+.13*cos(a);Z1=Z+.13*sin(a)
    y=.45+H+rand(.035,.112)
    pipe((X,.46,Z),(X1,y,Z1),.014,'41773f',N=4)
    size=rand(.074,.107)
    for l in range(5):
     t=a+tau*l/5
     orb(X1+cos(t)*size*.7,y+.022-sin(t)*.039,Z1+sin(t)*size*.7,size*.61,.042,size*.61,color,5,2)
    orb(X1,y+.053,Z1,size*.49,.038,size*.49,'ffdc50',6,3)
east_garden()

# 西厕所东门前「丁」字口绿化带与操场门口空地中央樱花花坛（保持原校园其余部分随机序列不变）
rng_before_west_wc=R.getstate()
def west_wc_and_cherry_plaza():
 # 1. 西厕所东门前「丁」字通道：
 #    - 一横（南北向，x in [-85.8, -79.0], z in [16.5, 36.5]）：连通男厕(z=18.52)、洗手台与女厕(z=32.48)
 #    - 一竖（东西向，x in [-79.2, -66.8], z in [23.1, 27.9]）：正中笔直通向南北主路(x=-63)
 pad(-82.4,25.5,6.8,20.2,'dcd2c2',.036)
 pad(-73.0,25.5,12.6,4.8,'83878b',.037)
 for s in (-1,1):
  pad(-73.0,25.5+s*2.45,12.4,.22,'e8dcc6',.040)
 # 2. 丁字竖路南北两侧实体绿化花坛（留出 x=-80 通道与 z=25.5 竖路 100% 畅通）
 for zc,depth in [(19.7,5.8),(32.3,7.8)]:
  xc,w=-73.0,10.8
  # 浅灰米色低矮花坛路缘石与内部草地土壤
  box(xc,.13,zc,w,.26,depth,'b5aa9a',True)
  box(xc,.265,zc,w+.12,.04,depth+.12,'ddd3c2')
  pad(xc,zc,w-.56,depth-.56,'598548',.286)
  # 花坛四周修剪整齐的低矮冬青绿篱带（仿实景前景绿篱，中心林下通透不挡教学楼视野）
  for side in (-1,1):
   hedge(xc,zc+side*(depth/2-.72),w-1.1,.82)
  for side in (-1,1):
   hedge(xc+side*(w/2-.72),zc,.82,depth-2.2)
 # 两片绿化带内种植 6 棵高挑疏朗乔木（透过树干正望揽月/腾飞楼红墙白栏）
 for x,z,h in [(-76.2,19.6,7.6),(-72.4,19.2,8.4),(-69.2,20.2,7.8),
               (-76.2,32.5,8.0),(-72.2,31.9,8.7),(-69.2,33.6,7.9)]:
  tree(x,z,h,False,lift=.88)
 # 南侧花坛内立一根白色校园高杆路灯（呼应实景图3）
 pole(-74.8,.28,30.6,5.6,.075,'eceae4')
 pipe((-74.8,5.82,30.6),(-74.1,6.05,30.6),.045,'eceae4')
 box(-73.95,6.04,30.6,.42,.10,.20,'fff4be')

 # 3. 操场门口（西厕所北侧）大片空地正中央圆形砖石花坛（预留给图4风格写实大樱花树）
 cx,cz=-84.0,-.75
 def crim(r):
  return [(cx+r*cos(i*tau/48),cz+r*sin(i*tau/48)) for i in range(48)]
 def cband(r1,y1,r2,y2,col):
  inner=crim(r1);outer=crim(r2)
  for i,(X,Z) in enumerate(inner):
   A,B=inner[i-1];C,D=outer[i-1];E,F=outer[i]
   face([(A,y1,B),(C,y2,D),(E,y2,F),(X,y1,Z)],tint(col,.96 if (i//2)%2 else 1))
 cband(2.58,.01,2.58,.095,'876558')
 cband(2.54,.095,2.54,.36,'b8745b')
 cband(2.54,.36,2.62,.40,'c49374')
 cband(2.62,.40,2.62,.47,'efe0c6')
 cband(2.62,.47,2.34,.47,'f7ebd6')
 cband(2.34,.47,2.34,.39,'aa8966')
 oval(cx,.402,cz,2.35,2.35,'5f8a48',48)
 hit(cx,.42,cz,4.2,1.1,4.2)
 round_beds.append([cx,cz,2.6,.47])
 # 树池内撒落自然粉白落樱花瓣与几块小园林石
 for i in range(56):
  ang=rand(0,tau);rr=rand(.55,2.15)
  oval(cx+cos(ang)*rr,.412,cz+sin(ang)*rr,rand(.06,.14),rand(.05,.11),pick(['ffd4e3','ffe9f0','ffb7cf','fff4f7']),6)
 # 树池外围方砖上淡淡飘落几圈春樱花瓣
 for i in range(72):
  ang=rand(0,tau);rr=rand(2.85,5.9)
  oval(cx+cos(ang)*rr,.028,cz+sin(ang)*rr,rand(.05,.11),rand(.04,.09),pick(['ffdbe8','fff0f5','ffc0d5']),5)
 # 操场门口空地四角再配 4 个贴地石缘樱花树池（共 5 棵宽伞大樱花树组成操场口樱花广场！）
 for sx,sz in [(-94.2,-5.2),(-94.2,4.2),(-73.8,-5.0),(-73.8,4.0)]:
  for y,r,col in [(.030,1.38,'ab9173'),(.038,1.30,'e8d8bd'),(.046,1.12,'649048'),(.052,.58,'7f5f47')]:
   oval(sx,y,sz,r,r,col,20)
  hit(sx,1.3,sz,.55,2.6,.55)
  for k in range(28):
   ang=rand(0,tau);rr=rand(.45,3.2)
   oval(sx+cos(ang)*rr,.054 if rr<1.1 else .028,sz+sin(ang)*rr,rand(.05,.11),rand(.04,.09),pick(['ffd4e3','ffeef4','ffc0d5']),5)
west_wc_and_cherry_plaza()
R.setstate(rng_before_west_wc)


# Soft contact shadows stored as a single world-space occlusion field.
import numpy as np
ao=np.ones((1656,2112),dtype=np.float32)
for x,y,z,w,h,d in solids:
 if h<.31 or y-h*.5>.8 or w>350:continue
 r=min(4.6,max(.8,h*.32))
 x0=max(0,int((x+214-w*.5-2*r)*6));x1=min(2112,int((x+214+w*.5+2*r)*6))
 z0=max(0,int((z+138-d*.5-2*r)*6));z1=min(1656,int((z+138+d*.5+2*r)*6))
 if x0>=x1 or z0>=z1:continue
 j,i=np.mgrid[z0:z1,x0:x1]
 dist=np.hypot(np.maximum(0,np.abs((i+.5)/6-214-x)-w*.5),np.maximum(0,np.abs((j+.5)/6-138-z)-d*.5))
 region=ao[z0:z1,x0:x1]
 np.minimum(region,1-.43*np.exp(-4*dist)-.49*np.exp(-dist*2/r),out=region)
(out/'shade.bin').write_bytes((ao*255).astype('uint8').tobytes())
instances={list(parts).index('desk'+str(i)):list(batches.values()) for i,batches in enumerate(desk_batches)}
instances[list(parts).index('bunks')]=list(bunk_groups.values())
with (out/'world.bin').open('wb') as f:
 f.write(struct.pack('<I',len(parts)))
 for v,n,k,i in parts.values():
  f.write(struct.pack('<II',len(v)//12,len(i)//4))
  for stream in (v,n,k,i):f.write(stream)
(out/'scene.json').write_text(json.dumps([solids,signs,plan,stairs,trees,rooms,panes,round_beds,instances,win_letters,list(parts).index('steel'),public_entries,serving,street_lights,class_lights],ensure_ascii=False),encoding='utf8')
print(len(parts),'chunks',sum(len(a[0])//12 for a in parts.values()),'vertices',len(solids),'colliders')



