// Minimal headless libretro runner: run.c core.so rom.smc script.txt outprefix
// script lines: "<frames> <buttons>" buttons letters: U D L R A B X Y S(start) E(select) or '-'
//               "shot <name>" saves PPM of current frame
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dlfcn.h>
#include <stdint.h>
#include <math.h>
#include "libretro.h"

static unsigned fmt = RETRO_PIXEL_FORMAT_0RGB1555;
static uint8_t fb[512 * 480 * 4]; static unsigned fw, fh; static size_t fpitch;
static int btn[16], btn2[16];

static bool env(unsigned cmd, void *data) {
  switch (cmd) {
    case RETRO_ENVIRONMENT_SET_PIXEL_FORMAT: fmt = *(unsigned *)data; return true;
    case RETRO_ENVIRONMENT_GET_SYSTEM_DIRECTORY:
    case RETRO_ENVIRONMENT_GET_SAVE_DIRECTORY: *(const char **)data = "."; return true;
    case RETRO_ENVIRONMENT_GET_CAN_DUPE: *(bool *)data = true; return true;
    default: return false;
  }
}
static FILE *vf; static long vframes;
static void dumpframe(void) {
  if (!vf || !fw) return; vframes++;
  for (unsigned y = 0; y < fh; y++) for (unsigned x = 0; x < fw; x++) {
    uint8_t r, g, b;
    if (fmt == RETRO_PIXEL_FORMAT_XRGB8888) { uint32_t p = *(uint32_t *)(fb + y * fpitch + x * 4); r = p >> 16; g = p >> 8; b = p; }
    else { uint16_t p = *(uint16_t *)(fb + y * fpitch + x * 2);
      if (fmt == RETRO_PIXEL_FORMAT_RGB565) { r = (p >> 11) << 3; g = ((p >> 5) & 63) << 2; b = (p & 31) << 3; }
      else { r = ((p >> 10) & 31) << 3; g = ((p >> 5) & 31) << 3; b = (p & 31) << 3; } }
    uint8_t px[3] = {r, g, b}; fwrite(px, 1, 3, vf);
  }
}
static void video(const void *d, unsigned w, unsigned h, size_t pitch) {
  if (d) { fw = w; fh = h; fpitch = pitch;
    for (unsigned y = 0; y < h; y++) memcpy(fb + y * pitch, (const uint8_t *)d + y * pitch, pitch); }
  dumpframe();
}
static void audio(int16_t l, int16_t r) {}
static double energy; static FILE *af; static size_t audiob(const int16_t *d, size_t f) { for(size_t i=0;i<f*2;i++) energy+=abs(d[i]); if(af) fwrite(d,4,f,af); return f; }
static void poll(void) {}
static int16_t input(unsigned port, unsigned dev, unsigned idx, unsigned id) {
  if (dev != RETRO_DEVICE_JOYPAD || port > 1) return 0; if (id >= 16) return 0; return port ? btn2[id] : btn[id];
}
static void shot(const char *name) {
  FILE *f = fopen(name, "wb"); fprintf(f, "P6 %u %u 255\n", fw, fh);
  for (unsigned y = 0; y < fh; y++) for (unsigned x = 0; x < fw; x++) {
    uint8_t r, g, b;
    if (fmt == RETRO_PIXEL_FORMAT_XRGB8888) { uint32_t p = *(uint32_t *)(fb + y * fpitch + x * 4); r = p >> 16; g = p >> 8; b = p; }
    else { uint16_t p = *(uint16_t *)(fb + y * fpitch + x * 2);
      if (fmt == RETRO_PIXEL_FORMAT_RGB565) { r = (p >> 11) << 3; g = ((p >> 5) & 63) << 2; b = (p & 31) << 3; }
      else { r = ((p >> 10) & 31) << 3; g = ((p >> 5) & 31) << 3; b = (p & 31) << 3; } }
    fputc(r, f); fputc(g, f); fputc(b, f);
  }
  fclose(f);
}
static unsigned A_menu,A_okind,A_oid,A_oprice,A_osold,A_starch,A_upg,A_wid,A_wave2; static int smart=0;
static unsigned A_ebl,A_ebx,A_eby,A_pt,A_px,A_py,A_state,A_pcx,A_pcy,A_et,A_ecx,A_ecy,A_esp,MAXE=32;
static int rd(uint8_t*r,unsigned a){return (int16_t)(r[a]|(r[a+1]<<8));}
static unsigned A_pcx2,A_pcy2,A_menu2,A_pdead,A_pdead2; static int coop=0;
static void steer(uint8_t *ram, int f, int px, int py, int *b, int rescue_x, int rescue_y) {
  double fx=0, fy=0; int close=0; int p2 = (b==btn2); double flee = p2? 52*52 : 70*70; double pickw = p2? 1.6 : 0.8;
  for (unsigned i=0;i<MAXE;i++){ if (rd(ram,A_et+2*i)<0) continue; int ex=rd(ram,A_ecx+2*i), ey=rd(ram,A_ecy+2*i);
    double dx=px-ex, dy=py-ey, d2=dx*dx+dy*dy+1; if (d2<flee){ fx+=dx/d2*400; fy+=dy/d2*400; } if (d2<18*18 && rd(ram,A_esp+2*i)==0) close=1; }
  if (A_ebl) for (unsigned i=0;i<16;i++){ if(rd(ram,A_ebl+2*i)==0) continue; int qx=((uint16_t)rd(ram,A_ebx+2*i)>>6)+4, qy=((uint16_t)rd(ram,A_eby+2*i)>>6)+4;
    double dx=px-qx, dy=py-qy, d2=dx*dx+dy*dy+1; if (d2<40*40){ fx+=dx/d2*600; fy+=dy/d2*600; } }
  double best=1e9,bx=0,by=0;
  for (unsigned i=0;i<32;i++){ if(!A_pt||rd(ram,A_pt+2*i)==0) continue; int qx=((uint16_t)rd(ram,A_px+2*i)>>6)+4, qy=((uint16_t)rd(ram,A_py+2*i)>>6)+4;
    double d=(qx-px)*(qx-px)+(qy-py)*(qy-py); if(d<best){best=d;bx=qx-px;by=qy-py;} }
  if (rescue_x>=0) { best=1; bx=rescue_x-px; by=rescue_y-py; double l=sqrt(bx*bx+by*by)+1; fx+=bx/l*1.5; fy+=by/l*1.5; }
  else if (best<1e9 && fabs(fx)+fabs(fy)<1.5){ double l=sqrt(best)+1; fx+=bx/l*pickw; fy+=by/l*pickw; }
  if (p2) { fx += 0.6*cos(f*0.03); fy += 0.6*sin(f*0.03); }
  double wx=0,wy=0; if(px<90)wx+=(90-px)*0.25; if(px>420)wx-=(px-420)*0.25; if(py<110)wy+=(110-py)*0.25; if(py>420)wy-=(py-420)*0.25;
  fx+=wx; fy+=wy; fx += (256-px)*0.002; fy += (268-py)*0.002;
  if (px>400 && fx>0) fx=-fx*0.5; if (px<110 && fx<0) fx=-fx*0.5; if (py>400 && fy>0) fy=-fy*0.5; if (py<130 && fy<0) fy=-fy*0.5;
  if (fx>0.3) b[RETRO_DEVICE_ID_JOYPAD_RIGHT]=1; if (fx<-0.3) b[RETRO_DEVICE_ID_JOYPAD_LEFT]=1;
  if (fy>0.3) b[RETRO_DEVICE_ID_JOYPAD_DOWN]=1; if (fy<-0.3) b[RETRO_DEVICE_ID_JOYPAD_UP]=1;
  if (close && (f&1) && rescue_x<0) b[RETRO_DEVICE_ID_JOYPAD_B]=1;
}
static unsigned p2off;
static void smartshop(uint8_t *ram, int t, int pad, unsigned amenu, int *b) {
  static int target[2]={-1,-1}, cool[2], tries[2];
  unsigned o = pad ? p2off : 0;
  if (cool[pad]>0) { cool[pad]--; return; }
  int cur=rd(ram,amenu), money=rd(ram,A_starch+o);
  int slots=0; for(int i=0;i<6;i++) if(rd(ram,A_wid+o+2*i)>=0) slots++;
  if (target[pad]<0) {
    int best=-1,bs=-1;
    for (int i=0;i<4;i++) { if (rd(ram,A_osold+o+2*i)) continue; int kind=rd(ram,A_okind+o+2*i), id=rd(ram,A_oid+o+2*i), price=rd(ram,A_oprice+o+2*i);
      if (price>money) continue; int sc=0;
      if (kind) { if (slots>=6) continue; sc = 80; } else { static const int itemsc[27]={70,60,50,20,65,55,30,25,75,70,80,90,75,60,85,85,50,60,60,50,60,50,60,50,40,30,40}; sc=itemsc[id<27?id:0]; }
      sc += price/4; if (sc>bs){bs=sc;best=i;} }
    static int rerolls[2];
    if (best<0 && money>40 && rerolls[pad]<4) { best=4; rerolls[pad]++; }
    else if (best<0 || tries[pad]>8) { best=5; tries[pad]=0; rerolls[pad]=0; }
    target[pad]=best; tries[pad]++;
  }
  if (getenv("BOTDBG")) fprintf(stderr,"shop pad%d t=%d cur=%d money=%d target=%d tries=%d slots=%d\n",pad,t,cur,money,target[pad],tries[pad],slots);
  if (cur!=target[pad]) { b[RETRO_DEVICE_ID_JOYPAD_DOWN]=1; cool[pad]=3; return; }
  b[RETRO_DEVICE_ID_JOYPAD_A]=1; target[pad]=-1; cool[pad]=12;
}
static void autobot(uint8_t *ram, int f) {
  int st = rd(ram,A_state);
  if (coop && st==2) { // player 2 steers itself; a living spud walks to the partner's grave
    int p1d=A_pdead?rd(ram,A_pdead):0, p2d=A_pdead2?rd(ram,A_pdead2):0;
    int x1=rd(ram,A_pcx), y1=rd(ram,A_pcy), x2=rd(ram,A_pcx2), y2=rd(ram,A_pcy2);
    if (!p2d) steer(ram, f, x2, y2, btn2, p1d? x1:-1, y1);
    if (!p1d) { steer(ram, f, x1, y1, btn, p2d? x2:-1, y2); return; }
    return; }
  if (coop && st==4 && A_menu2 && !(smart && p2off)) { static int c2=0; if (c2>0) c2--; else { int cur=rd(ram,A_menu2); if (cur!=5) { btn2[RETRO_DEVICE_ID_JOYPAD_DOWN]=1; c2=4; } else if ((f%30)<2) btn2[RETRO_DEVICE_ID_JOYPAD_A]=1; } }
  if (coop && st==1) { if ((f%40)<2) btn2[RETRO_DEVICE_ID_JOYPAD_RIGHT]=1; }
  if (st != 2) { // menus
    static int t=0; t++;
    if (st==4 && smart && A_okind) {
      smartshop(ram, t, 0, A_menu, btn);
      if (coop && p2off) smartshop(ram, t, 1, A_menu2, btn2);
      return; }
    if (st==4) { if ((t%240)<200) { if((t%20)<4) btn[RETRO_DEVICE_ID_JOYPAD_A]=1; else if((t%20)>=10&&(t%20)<14) btn[RETRO_DEVICE_ID_JOYPAD_DOWN]=1; }
                 else if ((t%240)>=220&&(t%240)<224) btn[RETRO_DEVICE_ID_JOYPAD_START]=1; }
    else if (st==3) {
      if (smart && A_upg) { // level up: prefer hp(0), armor(4), damage(1), regen(5)
        static const int pref[8]={90,70,30,20,80,60,25,10}; int best=0,bs=-1; for(int i=0;i<3;i++){int u=rd(ram,A_upg+2*i); int sc=pref[u&7]; if(sc>bs){bs=sc;best=i;}}
        int cur=rd(ram,A_menu); if (cur!=best) { if((t%4)<2) btn[RETRO_DEVICE_ID_JOYPAD_DOWN]=1; } else if ((t%6)<3) btn[RETRO_DEVICE_ID_JOYPAD_A]=1; }
      else if ((t%16)<3) btn[RETRO_DEVICE_ID_JOYPAD_A]=1;
      if (coop) memcpy(btn2, btn, sizeof btn); }
    return; }
  steer(ram, f, rd(ram,A_pcx), rd(ram,A_pcy), btn, -1, 0);
}
int main(int argc, char **argv) {
  void *h = dlopen(argv[1], RTLD_NOW); if (!h) { puts(dlerror()); return 1; }
#define S(n) typeof(&n) p_##n = dlsym(h, #n)
  S(retro_init); S(retro_load_game); S(retro_run); S(retro_set_environment); S(retro_set_video_refresh);
  S(retro_set_audio_sample); S(retro_set_audio_sample_batch); S(retro_set_input_poll); S(retro_set_input_state);
  S(retro_get_memory_data); S(retro_get_memory_size); S(retro_reset);
  if (getenv("AUDIO_OUT")) af = fopen(getenv("AUDIO_OUT"), "wb");
  if (getenv("VIDEO_OUT")) vf = fopen(getenv("VIDEO_OUT"), "wb");
  p_retro_set_environment(env); p_retro_init();
  p_retro_set_video_refresh(video); p_retro_set_audio_sample(audio); p_retro_set_audio_sample_batch(audiob);
  p_retro_set_input_poll(poll); p_retro_set_input_state(input);
  FILE *rf = fopen(argv[2], "rb"); fseek(rf, 0, SEEK_END); long n = ftell(rf); rewind(rf);
  void *rom = malloc(n); fread(rom, 1, n, rf); fclose(rf);
  struct retro_game_info gi = { argv[2], rom, (size_t)n, NULL };
  if (!p_retro_load_game(&gi)) { puts("load failed"); return 1; }
  FILE *sf = fopen(argv[3], "r"); char line[256]; long total = 0;
  while (fgets(line, sizeof line, sf)) {
    char a[64], b[64] = "-";
    if (sscanf(line, "%63s %63s", a, b) < 1) continue;
    if (!strcmp(a, "shot")) { char nm[300]; snprintf(nm, sizeof nm, "%s_%s.ppm", argv[4], b); shot(nm); continue; }
    if (!strcmp(a, "ramw")) { uint8_t *ram = p_retro_get_memory_data(RETRO_MEMORY_SYSTEM_RAM); unsigned addr, n; sscanf(line, "ramw %x %u", &addr, &n);
      printf("RAMW[%04x]:", addr); for (unsigned i=0;i<n;i++) printf(" %d", rd(ram, addr+2*i)); printf("\n"); continue; }
    if (!strcmp(a, "reset")) { p_retro_reset(); continue; }
    if (!strcmp(a, "sramdump")) { uint8_t *sr = p_retro_get_memory_data(RETRO_MEMORY_SAVE_RAM); size_t n = p_retro_get_memory_size(RETRO_MEMORY_SAVE_RAM); FILE *o = fopen(b, "wb"); if (o && sr) { fwrite(sr, 1, n, o); fclose(o); } printf("sram %zu bytes\n", n); continue; }
    if (!strcmp(a, "sramload")) { uint8_t *sr = p_retro_get_memory_data(RETRO_MEMORY_SAVE_RAM); size_t n = p_retro_get_memory_size(RETRO_MEMORY_SAVE_RAM); FILE *o = fopen(b, "rb"); if (o && sr) { fread(sr, 1, n, o); fclose(o); } continue; }
    if (!strcmp(a, "poke")) { uint8_t *ram = p_retro_get_memory_data(RETRO_MEMORY_SYSTEM_RAM); unsigned addr, v; sscanf(line, "poke %x %u", &addr, &v); ram[addr]=v&255; ram[addr+1]=v>>8; continue; }
    if (!strcmp(a, "ram")) { uint8_t *ram = p_retro_get_memory_data(RETRO_MEMORY_SYSTEM_RAM);
      unsigned addr = strtoul(b, 0, 16); printf("RAM[%04x]=%02x %02x\n", addr, ram[addr], ram[addr+1]); continue; }
    if (!strcmp(a, "addr")) { char nm[64]; unsigned v; sscanf(line, "addr %63s %x", nm, &v);
      if(!strcmp(nm,"state"))A_state=v; else if(!strcmp(nm,"pcx"))A_pcx=v; else if(!strcmp(nm,"pcy"))A_pcy=v;
      else if(!strcmp(nm,"e_type"))A_et=v; else if(!strcmp(nm,"e_cx"))A_ecx=v; else if(!strcmp(nm,"e_cy"))A_ecy=v;
      else if(!strcmp(nm,"menu_cur"))A_menu=v; else if(!strcmp(nm,"off_kind"))A_okind=v; else if(!strcmp(nm,"off_id"))A_oid=v; else if(!strcmp(nm,"off_price"))A_oprice=v; else if(!strcmp(nm,"off_sold"))A_osold=v; else if(!strcmp(nm,"starch"))A_starch=v; else if(!strcmp(nm,"upg"))A_upg=v; else if(!strcmp(nm,"w_id"))A_wid=v; else if(!strcmp(nm,"smart"))smart=v;
      else if(!strcmp(nm,"pcx2"))A_pcx2=v; else if(!strcmp(nm,"pcy2"))A_pcy2=v; else if(!strcmp(nm,"menu_cur2"))A_menu2=v; else if(!strcmp(nm,"pdead"))A_pdead=v; else if(!strcmp(nm,"pdead2"))A_pdead2=v; else if(!strcmp(nm,"coop"))coop=v; else if(!strcmp(nm,"p2off"))p2off=v;
      else if(!strcmp(nm,"e_spawn"))A_esp=v; else if(!strcmp(nm,"maxe"))MAXE=v; else if(!strcmp(nm,"p_type"))A_pt=v; else if(!strcmp(nm,"p_x"))A_px=v; else if(!strcmp(nm,"p_y"))A_py=v; else if(!strcmp(nm,"eb_life"))A_ebl=v; else if(!strcmp(nm,"eb_x"))A_ebx=v; else if(!strcmp(nm,"eb_y"))A_eby=v; continue; }
    if (!strcmp(a, "waitstate")) { int want = atoi(b); uint8_t *ram = p_retro_get_memory_data(RETRO_MEMORY_SYSTEM_RAM);
      for (int f = 0; f < 6000; f++) { if (rd(ram,A_state)==want || rd(ram,A_state)==5) break; memset(btn, 0, sizeof btn); memset(btn2, 0, sizeof btn2); autobot(ram, f); p_retro_run(); total++; } continue; }
    if (!strcmp(a, "waitwave")) { unsigned addr; int want; sscanf(line, "waitwave %x %d", &addr, &want); uint8_t *ram = p_retro_get_memory_data(RETRO_MEMORY_SYSTEM_RAM);
      for (int f = 0; f < 200000; f++) { if (rd(ram,addr)>=want && rd(ram,A_state)==4) break; memset(btn, 0, sizeof btn); memset(btn2, 0, sizeof btn2); autobot(ram, f); p_retro_run(); total++; } continue; }
    if (!strcmp(a, "auto")) { int n = atoi(b); uint8_t *ram = p_retro_get_memory_data(RETRO_MEMORY_SYSTEM_RAM);
      for (int f = 0; f < n; f++) { if (getenv("STOPDEAD") && rd(ram,A_state)==5 && f>120) break; memset(btn, 0, sizeof btn); memset(btn2, 0, sizeof btn2); autobot(ram, f); p_retro_run(); } total += n; continue; }
    int frames = atoi(a); memset(btn, 0, sizeof btn); memset(btn2, 0, sizeof btn2);
    for (char *c = b; *c; c++) switch (*c) {
      case 'U': btn[RETRO_DEVICE_ID_JOYPAD_UP] = 1; break; case 'D': btn[RETRO_DEVICE_ID_JOYPAD_DOWN] = 1; break;
      case 'L': btn[RETRO_DEVICE_ID_JOYPAD_LEFT] = 1; break; case 'R': btn[RETRO_DEVICE_ID_JOYPAD_RIGHT] = 1; break;
      case 'A': btn[RETRO_DEVICE_ID_JOYPAD_A] = 1; break; case 'B': btn[RETRO_DEVICE_ID_JOYPAD_B] = 1; break;
      case 'X': btn[RETRO_DEVICE_ID_JOYPAD_X] = 1; break; case 'Y': btn[RETRO_DEVICE_ID_JOYPAD_Y] = 1; break;
      case 'S': btn[RETRO_DEVICE_ID_JOYPAD_START] = 1; break; case 'E': btn[RETRO_DEVICE_ID_JOYPAD_SELECT] = 1; break;
      case 'u': btn2[RETRO_DEVICE_ID_JOYPAD_UP] = 1; break; case 'd': btn2[RETRO_DEVICE_ID_JOYPAD_DOWN] = 1; break;
      case 'l': btn2[RETRO_DEVICE_ID_JOYPAD_LEFT] = 1; break; case 'r': btn2[RETRO_DEVICE_ID_JOYPAD_RIGHT] = 1; break;
      case 'a': btn2[RETRO_DEVICE_ID_JOYPAD_A] = 1; break; case 'b': btn2[RETRO_DEVICE_ID_JOYPAD_B] = 1; break;
      case 's': btn2[RETRO_DEVICE_ID_JOYPAD_START] = 1; break; case 'e': btn2[RETRO_DEVICE_ID_JOYPAD_SELECT] = 1; break; case 'x': btn2[RETRO_DEVICE_ID_JOYPAD_X] = 1; break; }
    for (int i = 0; i < frames; i++) p_retro_run();
    total += frames;
  }
  printf("ran %ld frames, audio energy %.0f\n", total, energy);
  return 0;
}
