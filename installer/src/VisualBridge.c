/* Position-independent stub for the RTM frame. No globals, no imports. Original call first; bridge only on E_NOINTERFACE. */
typedef unsigned long long Q; typedef long HR; typedef void*P;
typedef struct{unsigned a;unsigned short b,c;unsigned char d[8];}GUID_;
typedef struct{P child,shared,target;}ENT;
typedef struct{HR(*tls)(const GUID_*,P*);volatile long n,hr[8];ENT e[32];}ST;
#define VT(o,i) ((*(P**)(o))[i])
#define REL(o) if(o)((unsigned long(*)(P))VT(o,2))(o)
/* Device of a current visual, asked for through interfaces: visual -> ICompositionObject -> Compositor -> device. No fixed offsets. */
#define DEVICE(visual,g,obj_,comp_,dev_,hr_) \
  g.a=0xbcb4ad45;g.b=0x7609;g.c=0x4550;g.d[0]=0x93;g.d[1]=0x4f;g.d[2]=0x16;g.d[3]=0x00;g.d[4]=0x2a;g.d[5]=0x68;g.d[6]=0xfd;g.d[7]=0xed; \
  hr_=((HR(*)(P,P,P*))VT(visual,0))(visual,(P)&g,&obj_); \
  if(hr_>=0){hr_=((HR(*)(P,P*))VT(obj_,6))(obj_,&comp_);REL(obj_);} \
  g.a=0xd14b6158;g.b=0xc3fa;g.c=0x4bce;g.d[0]=0x9c;g.d[1]=0x1f;g.d[2]=0xb6;g.d[3]=0x1d;g.d[4]=0x86;g.d[5]=0x65;g.d[6]=0xea;g.d[7]=0xb0; \
  if(hr_>=0){hr_=((HR(*)(P,P,P*))VT(comp_,0))(comp_,(P)&g,&dev_);REL(comp_);}
#pragma code_seg(".stub$a")
__declspec(noinline) HR bridge_add(P parent,P child,int above,P ref){
  volatile Q m=0x1122334455667788ULL;volatile ST*s=(volatile ST*)m; HR h; P d=0,l=0,sh=0,hd=0,tg=0; int i; P ob=0,co=0; volatile GUID_ g;
  h=((HR(*)(P,P,int,P))VT(parent,16))(parent,child,above,ref);
  if(h!=(HR)0x80004002)return h;
  s->n++; for(i=0;i<8;i++)s->hr[i]=1;
  for(i=0;i<32;i++)if(!s->e[i].child)break; if(i==32)return h;
  DEVICE(parent,g,ob,co,d,h) if((s->hr[0]=h)<0)goto x;
  if((s->hr[1]=s->tls((const GUID_*)&g,&l))<0)goto x;
  g.a=0xe8de1639;g.b=0x4331;g.c=0x4b26;g.d[0]=0xbc;g.d[1]=0x5f;g.d[2]=0x6a;g.d[3]=0x32;g.d[4]=0x1d;g.d[5]=0x34;g.d[6]=0x7a;g.d[7]=0x85;
  if((s->hr[2]=((HR(*)(P,P,P*))VT(d,27))(d,(P)&g,&sh))<0)goto x;
  if((s->hr[3]=((HR(*)(P,P,P*))VT(d,28))(d,sh,&hd))<0)goto x;
  g.a=0xeacdd04c;g.b=0x117e;g.c=0x4e17;g.d[0]=0x88;g.d[1]=0xf4;g.d[2]=0xd1;g.d[3]=0xb1;g.d[4]=0x2b;g.d[5]=0x0e;g.d[6]=0x3d;g.d[7]=0x89;
  if((s->hr[4]=((HR(*)(P,P,P,P*))VT(l,29))(l,hd,(P)&g,&tg))<0)goto x;
  if((s->hr[5]=((HR(*)(P,P))VT(tg,3))(tg,child))<0)goto x;
  if((s->hr[6]=((HR(*)(P,P,int,P))VT(parent,16))(parent,sh,above,ref))<0)goto x;
  s->e[i].child=child;s->e[i].shared=sh;s->e[i].target=tg;sh=0;tg=0;
  s->hr[7]=((HR(*)(P))VT(l,3))(l); ((HR(*)(P))VT(d,3))(d); h=0;
x:REL(tg);REL(sh);REL(l);REL(d);return h;}
#pragma code_seg(".stub$b")
__declspec(noinline) HR bridge_remove(P parent,P child){
  volatile Q m=0x1122334455667788ULL;volatile ST*s=(volatile ST*)m;int i;HR h;P sh,tg,d=0,ob=0,co=0;HR q;volatile GUID_ g;
  for(i=0;i<32;i++)if(s->e[i].child==child)break;
  if(!child||i==32)return ((HR(*)(P,P))VT(parent,17))(parent,child);
  sh=s->e[i].shared;tg=s->e[i].target;s->e[i].child=0;
  h=((HR(*)(P,P))VT(parent,17))(parent,sh);((HR(*)(P,P))VT(tg,3))(tg,0);
  DEVICE(parent,g,ob,co,d,q) if(q>=0){((HR(*)(P))VT(d,3))(d);REL(d);}
  REL(tg);REL(sh);return h;}
