import bpy as b,math,json
from math import sin,cos,pi
from mathutils import Vector
b.ops.wm.read_factory_settings(use_empty=True)
import os
D=os.path.dirname(os.path.abspath(__file__))+"/"
mats={}
for n,c in zip('ink teal gold tan wood cream red steel blue dark paper green brown brass white'.split(),'16212c 107479 e7ad4c c98546 843c22 fde6bb c23325 a4adb2 3165a3 080e16 d5ab73 47735b 46271f b26a29 fff6e6'.split()):
 m=b.data.materials.new(n);m.diffuse_color=[(int(c[k:k+2],16)/255)**2.2 for k in (0,2,4)]+[1];m.metallic=.72 if n in ['gold','steel','brass'] else .05;m.roughness=.24 if n in ['gold','blue','steel'] else .51;mats[n]=m
def root(n,p=(0,0,0)):
 o=b.data.objects.new(n,None);b.context.collection.objects.link(o);o.location=p;return o
def begin(n):
 global R,P
 R=root(n);P=R
def part(n,p):
 global P
 P=root(n,p);P.parent=R;return P
def obj(o,p,m,e=0,r=(0,0,0)):
 o.parent=P;o.location=Vector(p)-(P.location if P!=R else Vector());o.data.materials.append(mats[m]);o.rotation_euler=r
 if e:
  a=o.modifiers.new('Edge','BEVEL');a.width=e;a.segments=2;a.harden_normals=True
 return o
def box(x,y,z,w,d,h,m,e=.003,r=0):
 b.ops.mesh.primitive_cube_add(size=1);o=b.context.object
 for v in o.data.vertices:v.co.x*=w;v.co.y*=d;v.co.z*=h
 return obj(o,(x,y,z),m,min(e,min(w,d,h)*.42),(0,r,0))
def cyl(x,y,z,a,h,m,f=False,N=24):
 b.ops.mesh.primitive_cylinder_add(vertices=N,radius=a,depth=h);return obj(b.context.object,(x,y,z),m,min(a*.12,h*.12),(pi/2 if f else 0,0,0))
def ring(x,y,z,a,t,m,f=True):
 b.ops.mesh.primitive_torus_add(major_radius=a,minor_radius=t,major_segments=32,minor_segments=8);obj(b.context.object,(x,y,z),m,0,(pi/2 if f else 0,0,0))
data=[]
def end(name,value):
 global P
 P=R;b.context.view_layer.update()
 for o in list(R.children_recursive):
  if o.type=='EMPTY':continue
  o.name=o.data.materials[0].name
 b.ops.object.select_all(action='DESELECT')
 for par in [R]+[o for o in R.children if o.type=='EMPTY']:
  a=[o for o in par.children if o.type=='MESH']
  for o in a:o.select_set(True)
  b.context.view_layer.objects.active=a[0];b.ops.object.convert(target='MESH');b.ops.object.join();b.context.object.name=par.name+'_mesh';b.ops.object.select_all(action='DESELECT')
 b.context.view_layer.update()
 vv=[o.matrix_world@Vector(v) for o in R.children_recursive if o.type=='MESH' for v in o.bound_box]
 for o in R.children:o.location.z-=min(v.z for v in vv)
 for o in [R]+list(R.children_recursive):o.select_set(True)
 b.ops.export_scene.gltf(filepath=D+'modeller/'+R.name+'.glb',use_selection=True,export_format='GLB',export_animations=False)
 data.append(dict(id=R.name,ad=name,tl=value,boyut=[round(max(v[i] for v in vv)-min(v[i] for v in vv),4) for i in [0,2,1]],parcalar=[o.name for o in R.children if o.type=='EMPTY']))
 for o in list(R.children_recursive)+[R]:b.data.objects.remove(o,do_unlink=True)
def shell(w,d,h,m,t=.012):
 box(0,0,t/2,w,d,t,m)
 for s in [-1,1]:
  box(0,s*(d-t)/2,h/2,w,t,h,m)
  box(s*(w-t)/2,0,h/2,t,d-t*2,h,m)
for i,(n,m) in enumerate([('sandik','teal'),('bavul','wood'),('alet_cantasi','red'),('mucevher','green')]):
 begin(n);w,d,h=[(.8,.48,.36),(.63,.42,.14),(.46,.22,.18),(.21,.15,.085)][i];t=w*.02
 shell(w,d,h,m,t);box(0,0,t*1.1,w-2*t,d-2*t,t*.3,'brown')
 box(0,0,t*.6,w+t,d+t,t,"brass")
 for s in [-1,1]:
  for q in [-1,1]:
   box(s*(w-t)/2,q*(d-t)/2,h*.5,2*t,2*t,h,'gold')
   for z in [t*2,h-t*2]:cyl(s*(w-t)/2,q*(d+t)/2,z,t*.37,t*.4,'brass',True,10)
  box(s*w*.29,0,h*.5,t*2,d+t*.4,h,'brown')
  box(s*w*.29,-d/2-t*.3,h*.78,t*2,t,t*3,'gold')
  cyl(s*w*.29,-d/2-t,h*.78,t*.42,t*.5,'ink',True)
  box(s*w*.09,-d/2-t,h*.53,t,t*3,t*1.5,'gold')
 box(0,-d/2-t*2.5,h*.53,w*.19,t*1.2,t*1.4,'brown')
 part('Lid',(0,d/2,h));box(0,0,h+w*.05,w,d,w*.1,m,t)
 box(0,0,h+t*.5,w+t,d+t,t,'gold')
 for s in [-1,1]:box(s*w*.29,0,h+w*.055,t*2,d+t*.5,w*.101,'brown')
 end(['Pirinç köşeli sandık','Deri bavul','Takım çantası','Kadife mücevher kutusu'][i],[4200,1100,850,1700][i])
begin('koli');shell(.52,.4,.36,'paper',.006)
for s in [-1,1]:
 part('FlapY'+str(s),(0,s*.2,.36));box(0,s*.1,.36,.52,.199,.006,'paper')
 part('FlapX'+str(s),(s*.26,0,.353));box(s*.13,0,.353,.259,.39,.005,'tan')
part('Tape',(0,0,.365));box(0,0,.365,.52,.05,.003,'tan')
P=R;box(-.095,-.201,.22,.18,.004,.1,'white')
for j in range(17):box(-.16+.007*j,-.204,.224,.002+(j%3)*.001,.002,.05,'ink')
end('Bantlı koli',35)
begin('kamera')
box(0,0,.044,.146,.055,.088,'steel',.009);box(0,0,.04,.148,.057,.056,'ink',.008)
for x in [-.05,.045]:cyl(x,0,.092,.014,.011,'steel')
for j,(a,m) in enumerate(zip([.035,.032,.033,.028,.026,.022,.019,.016,.012],['steel','ink','gold','ink','steel','dark','blue','ink','blue'])):cyl(0,-.03-.005*j,.04,a,.006,m,True,36)
box(.041,-.029,.077,.027,.005,.014,'dark');box(.041,-.032,.077,.019,.002,.009,'blue')
for j in range(12):box(-.064+j*.0024,-.029,.04,.001,.002,.043,'brown')
end('Analog fotoğraf makinesi',7800)
begin('cep_saati');cyl(0,0,.033,.033,.012,'gold',True,48);cyl(0,-.006,.033,.029,.002,'cream',True,48);ring(0,-.007,.033,.03,.002,'gold')
for j in range(60):
 a=j*pi/30;box(.025*sin(a),-.0074,.033+.025*cos(a),.0013 if j%5==0 else .0005,.0005,.005 if j%5==0 else .002,'ink',0,a)
for a,l in [(-1,.017),(.86,.024)]:box(l*sin(a)/2,-.008,.033+l*cos(a)/2,.0015,.001,l,'dark',0,a)
cyl(0,-.009,.033,.002,.002,'red',True);cyl(0,0,.068,.004,.006,'gold');ring(0,0,.078,.008,.0016,'gold')
end('Altın cep saati',24500)
begin('radyo');box(0,0,.122,.38,.16,.244,'wood',.028);box(0,-.08,.122,.341,.015,.201,'brown',.007);box(0,-.09,.156,.31,.01,.102,'paper')
for i in range(27):box(-.143+.011*i,-.096,.157,.005,.006,.098,'brass')
box(0,-.09,.064,.183,.009,.039,'ink')
for j in range(25):box((j-12)*.0067,-.096,.065,.001,.003,.012+.008*(j%3==0),'cream')
box(.021,-.098,.064,.003,.002,.035,'red')
for s in [-1,1]:
 cyl(s*.124,-.1,.063,.024,.024,'gold',True);cyl(s*.124,-.114,.063,.018,.009,'brown',True)
end('Ceviz kasalı radyo',3300)
begin('televizyon')
box(0,0,.22,.58,.37,.4,'wood',.034);box(0,-.183,.22,.551,.05,.37,'ink',.022);box(-.05,-.205,.22,.422,.055,.33,'steel',.027);box(-.05,-.22,.22,.397,.071,.305,'ink',.035)
for s in [-1,1]:
 box(s*.19,0,.012,.055,.31,.024,'dark')
 cyl(.212,-.22,.295+s*.04,.032,.04,'steel',True);box(.212,-.243,.295+s*.04,.008,.01,.048,'ink',.002,s*.45)
for i in range(11):box(.213,-.21,.073+i*.011,.081,.01,.005,'steel')
end('Tüplü televizyon',1600)
begin('plakcalar')
box(0,0,.04,.45,.36,.08,'wood',.012);box(0,0,.08,.438,.35,.01,'ink')
for a,z,m in [(.157,.09,'steel'),(.15,.097,'dark'),(.049,.103,'red'),(.006,.109,'gold')]:cyl(-.05,0,z,a,.011,m,False,48)
for i in range(6):ring(-.05,0,.103,.067+i*.014,.0008,'ink',False)
cyl(.167,.113,.112,.026,.064,'steel');box(.167,-.012,.14,.012,.26,.014,'steel');box(.167,-.135,.128,.025,.045,.024,'red')
part('Cover',(0,.18,.087));box(0,0,.17,.45,.36,.012,'teal')
for s in [-1,1]:box(s*.218,0,.127,.012,.36,.08,'teal')
end('Portatif pikap',5600)
begin('kasa');shell(.45,.36,.46,'ink',.024);box(0,0,.446,.45,.36,.028,'ink')
# remove fixed front wall
for o in list(R.children):
 if o.location.y<-.16:b.data.objects.remove(o,do_unlink=True)
part('Door',(-.21,-.18,.23));box(0,-.182,.23,.413,.04,.411,'green',.009)
for a,y,m in [(.074,-.21,'gold'),(.061,-.22,'dark'),(.038,-.24,'steel')]:cyl(.072,y,.25,a,.026,m,True)
for j in range(24):
 a=j*pi/12;box(.072+.053*sin(a),-.235,.25+.053*cos(a),.003,.003,.009,'cream',0,a)
box(-.123,-.245,.24,.023,.022,.17,'gold')
for z in [.17,.31]:box(-.123,-.222,z,.021,.052,.018,'gold')
end('Şifreli kasa',6400)
begin('komodin');box(0,0,.61,.55,.44,.045,'wood',.01)
for s in [-1,1]:
 box(s*.241,0,.33,.036,.4,.53,'wood')
 for q in [-1,1]:box(s*.21,q*.16,.052,.045,.045,.104,'brown')
box(0,.19,.34,.45,.02,.52,'brown');box(0,0,.09,.5,.4,.04,'wood')
for i in range(3):
 z=.115+.157*i;part('Drawer'+str(i),(0,0,z));box(0,0,z,.44,.36,.012,'tan')
 for s in [-1,1]:box(s*.211,0,z+.058,.016,.36,.12,'tan')
 box(0,.17,z+.06,.43,.016,.12,'tan');box(0,-.19,z+.07,.445,.035,.148,'wood',.009);box(0,-.21,z+.07,.381,.012,.092,'brown');cyl(0,-.23,z+.07,.021,.04,'gold',True)
end('Üç çekmeceli komodin',2200)
begin('palet')
for s in [-.48,0,.48]:
 box(s,0,.01,.15,.8,.02,'tan')
 for q in [-.34,0,.34]:box(s,q,.063,.14,.12,.086,'wood')
for j in range(7):
 box((j-3)*.177,0,.117,.137,.8,.022,'paper')
 for q in [-.34,.34]:cyl((j-3)*.177,q,.128,.005,.002,'ink',False,8)
end('Ahşap palet',180)
begin('raf')
for s in [-1,1]:
 for q in [-1,1]:
  box(s*.59,q*.23,.95,.045,.045,1.9,'teal')
  for j in range(12):box(s*.59,q*.23-.023,.135+j*.148,.012,.002,.028,'ink')
for j in range(5):
 box(0,0,.12+j*.42,1.2,.48,.045,'tan')
 for s in [-1,1]:box(0,s*.241,.12+j*.42,1.21,.012,.053,'red')
end('Sanayi rafı',1200)
begin('gramofon');box(0,0,.064,.39,.36,.11,'wood',.018)
for z in [.015,.12]:box(0,0,z,.41,.38,.027,'brown',.007)
for a,z,m in [(.154,.14,'gold'),(.147,.149,'ink'),(.037,.156,'red')]:cyl(-.02,-.016,z,a,.012,m,False,48)
cyl(.158,.15,.239,.02,.21,'brass')
v=[];faces=[]
for i in range(13):
 t=i/12;ang=t*1.3;r=.018+.181*t**3
 for j in range(32):
  a=j*pi/16;u=r*(1+.045*(-1)**j);v.append((.158-.18*t+u*cos(a),.15-.27*t*t+u*sin(a)*cos(ang),.34+.28*sin(ang)+u*sin(a)*sin(ang)))
  if i:
   k=32*i+j;l=32*i+(j+1)%32;faces.append((k-32,l-32,l,k))
mesh=b.data.meshes.new('Horn');mesh.from_pydata(v,[],faces);o=b.data.objects.new('Horn',mesh);b.context.collection.objects.link(o);obj(o,(0,0,0),"gold");o.modifiers.new("metal","SOLIDIFY").thickness=.001
end('Pirinç borulu gramofon',14800)
json.dump(data,open(D+"esya.json","w"),ensure_ascii=False,indent=2)
