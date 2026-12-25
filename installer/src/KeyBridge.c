/* Keyboard for the page process. Position-independent: no globals, no imports.
   Current Windows sends the keys of a page through its input service, which the 2015 page code does not know, so they are lost.
   page_get_message replaces the page loop's GetMessageW and, once, points imm32's own reference to msctf!TF_Notify (in this
   process only) at key_notify. key_notify leaves to Windows only what the input method needs: its switch keys, everything while
   text is being composed, and characters while it is on. All other keys go to the page as ordinary messages. */
typedef unsigned long long Q; typedef long HR; typedef void*P; typedef unsigned char B;
typedef struct{unsigned a;unsigned short b,c;unsigned char d[8];}GUID_;
typedef struct{unsigned short vt,r[3];Q v[2];}VAR;
typedef struct{int(*notify)(unsigned,Q,P);HR(*mgr)(P*);long state;}ST;
#define VT(o,i) ((*(P**)(o))[i])
#define REL(o) if(o)((unsigned long(*)(P))VT(o,2))(o)
#define QI(o,g,r) ((HR(*)(P,P,P*))VT(o,0))(o,(P)&g,&r)
#define SET(g,A,B_,C_,a0,a1,a2,a3,a4,a5,a6,a7) g.a=A;g.b=B_;g.c=C_;g.d[0]=a0;g.d[1]=a1;g.d[2]=a2;g.d[3]=a3;g.d[4]=a4;g.d[5]=a5;g.d[6]=a6;g.d[7]=a7
/* make_patches.py turns this constant into the address the DLL is loaded at. The offsets are eModel's import slots and this project's data. */
#define BASE volatile Q m_=0x1122334455667788ULL;B*const b=(B*)m_;ST*const s=(ST*)(b+STATE)
#define IMP(rva,t) (*(t*)(b+(rva)))
typedef short(*DOWNF)(int);typedef P(*MODF)(P);typedef P(*PROCF)(P,P);typedef int(*PROTF)(P,Q,unsigned,P);typedef int(*GETF)(P,P,unsigned,unsigned);
#define DOWN(k) (IMP(0x2ec208,DOWNF)(k)<0)
#pragma code_seg(".stub$a")
__declspec(noinline) int key_notify(unsigned code,Q key,P info){
  BASE;P t=0,x=0,y=0,z=0,w=0,e=0;int open=0,comp=0;unsigned long got=0;unsigned k=(unsigned short)key;volatile GUID_ g;VAR v;
  if((code>>16)!=2)goto pass;
  if((k>=0x15&&k<=0x1f&&k!=0x1b)||k==0xe5||k==0xe7||(k>=0xf0&&k<=0xf5))goto pass;
  if(s->mgr(&t)!=0||!t)return 0;
  SET(g,0x7dcf57ac,0x18ad,0x438b,0x82,0x4d,0x97,0x9b,0xff,0xb7,0x4b,0x7c);            /* ITfCompartmentMgr */
  if(QI(t,g,x)>=0){
    SET(g,0x58273aad,0x01bb,0x4164,0x95,0xc6,0x75,0x5b,0xa0,0xb5,0x16,0x2d);          /* keyboard open or closed */
    if(((HR(*)(P,P,P*))VT(x,3))(x,(P)&g,&y)>=0&&y){
      *(volatile unsigned short*)&v.vt=0;
      if(((HR(*)(P,VAR*))VT(y,4))(y,&v)==0&&v.vt==3)open=(int)v.v[0]!=0;
      REL(y);y=0;}
    REL(x);x=0;}
  if(((HR(*)(P,P*))VT(t,7))(t,&x)==0&&x){                                              /* the document with the focus */
    if(((HR(*)(P,P*))VT(x,6))(x,&y)==0&&y){                                            /* its text */
      SET(g,0xd40c8aae,0xac92,0x4fc7,0x9a,0x11,0x0e,0xe0,0xe2,0x3a,0xa3,0x9b);        /* ITfContextComposition */
      if(QI(y,g,z)>=0){
        if(((HR(*)(P,P*))VT(z,4))(z,&e)>=0&&e){((HR(*)(P,unsigned long,P*,unsigned long*))VT(e,4))(e,1,&w,&got);if(got){comp=1;REL(w);}REL(e);}
        REL(z);}
      REL(y);}
    else open=0;
    REL(x);}
  else open=0;
  REL(t);
  if(comp)goto pass;
  if(open&&(k==0x20||(k>=0x30&&k<=0x5a)||(k>=0x60&&k<=0x6f)||(k>=0xba&&k<=0xe2))&&!DOWN(0x11)&&!DOWN(0x12))goto pass;
  return 0;
pass:return s->notify(code,key,info);}
#pragma code_seg(".stub$b")
__declspec(noinline) int page_get_message(P msg,P wnd,unsigned lo,unsigned hi){
  BASE;
  if(!s->state){
    MODF mod=IMP(0x2eb5d8,MODF);PROCF proc=IMP(0x2eb490,PROCF);PROTF prot=IMP(0x2eb338,PROTF);
    B*im=mod(b+TEXT);P ms=mod(b+TEXT+20);
    if(im&&ms){
      P no=proc(ms,b+TEXT+40),mg=proc(ms,b+TEXT+50);unsigned*d,r,i,old;B*n,*q;Q*slot,*name;
      s->state=2;                                                                      /* one attempt; 1 = working */
      r=*(unsigned*)(im+*(unsigned*)(im+60)+24+112+13*8);                              /* delay-loaded imports */
      if(no&&mg&&r)for(d=(unsigned*)(im+r);d[1];d+=8){
        name=(Q*)(im+d[4]);slot=(Q*)(im+d[3]);
        for(;*name;name++,slot++){
          if(*name>>63)continue;
          n=im+*name+2;q=b+TEXT+40;for(i=0;n[i]==q[i]&&q[i];i++);
          if(n[i]||q[i])continue;
          s->notify=(int(*)(unsigned,Q,P))no;s->mgr=(HR(*)(P*))mg;
          if(prot(slot,8,4,&old)){*(volatile Q*)slot=(Q)(b+NOTIFY);prot(slot,8,old,&i);s->state=1;}
          goto done;}}}}
done:return IMP(0x2ebf80,GETF)(msg,wnd,lo,hi);}
