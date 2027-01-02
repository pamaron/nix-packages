#define _GNU_SOURCE
#include <wayland-client.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <unistd.h>
#include <sys/mman.h>
#include <signal.h>
#include "workspace.h"
#include "capture-source.h"
#include "image-copy.h"
#include "workspace-source.h"

/* One-shot workspace capture. Output is binary PPM; exit 77 means unsupported.
 * There is no focus/workspace mutation, and no fallback to monitor capture. */
static struct wl_display *display;
static struct wl_shm *shm;
static struct ext_workspace_manager_v1 *workspaces;
static struct ext_image_copy_capture_manager_v1 *copier;
static struct hyprland_workspace_image_capture_source_manager_v1 *sources;
struct workspace { struct ext_workspace_handle_v1 *handle; char *name; int removed; };
static struct workspace entries[512];
static int entry_count, constraints_done, finished, failed, shm_supported;
static uint32_t width, height, format, transform;
static void die(const char *message) { fprintf(stderr,"workspace-capture: %s\n",message); exit(1); }
static void timeout_handler(int signal) { (void)signal; _exit(124); }
static void ws_id(void *data, struct ext_workspace_handle_v1 *h, const char *id) {}
static void ws_name(void *data, struct ext_workspace_handle_v1 *h, const char *name) {
    struct workspace *w=data; free(w->name); w->name=strdup(name);
}
static void ws_coordinates(void *data, struct ext_workspace_handle_v1 *h, struct wl_array *a) {}
static void ws_state(void *data, struct ext_workspace_handle_v1 *h, uint32_t state) {}
static void ws_caps(void *data, struct ext_workspace_handle_v1 *h, uint32_t caps) {}
static void ws_removed(void *data, struct ext_workspace_handle_v1 *h) { ((struct workspace*)data)->removed=1; }
static const struct ext_workspace_handle_v1_listener ws_listener={
    .id=ws_id,.name=ws_name,.coordinates=ws_coordinates,.state=ws_state,.capabilities=ws_caps,.removed=ws_removed};
static void group_caps(void *d,struct ext_workspace_group_handle_v1 *g,uint32_t c) {}
static void group_output(void *d,struct ext_workspace_group_handle_v1 *g,struct wl_output *o) {}
static void group_workspace(void *d,struct ext_workspace_group_handle_v1 *g,struct ext_workspace_handle_v1 *w) {}
static void group_removed(void *d,struct ext_workspace_group_handle_v1 *g) { ext_workspace_group_handle_v1_destroy(g); }
static const struct ext_workspace_group_handle_v1_listener group_listener={
    .capabilities=group_caps,.output_enter=group_output,.output_leave=group_output,
    .workspace_enter=group_workspace,.workspace_leave=group_workspace,.removed=group_removed};
static void manager_group(void *d,struct ext_workspace_manager_v1 *m,struct ext_workspace_group_handle_v1 *g) {
    ext_workspace_group_handle_v1_add_listener(g,&group_listener,NULL);
}
static void manager_workspace(void *d,struct ext_workspace_manager_v1 *m,struct ext_workspace_handle_v1 *h) {
    if(entry_count>=512)die("too many workspaces");
    struct workspace *w=&entries[entry_count++]; w->handle=h;
    ext_workspace_handle_v1_add_listener(h,&ws_listener,w);
}
static void manager_done(void *d,struct ext_workspace_manager_v1 *m) {}
static void manager_finished(void *d,struct ext_workspace_manager_v1 *m) { die("workspace manager stopped"); }
static const struct ext_workspace_manager_v1_listener manager_listener={
    .workspace_group=manager_group,.workspace=manager_workspace,.done=manager_done,.finished=manager_finished};
static void global(void *d,struct wl_registry *r,uint32_t name,const char *interface,uint32_t version) {
    if(!strcmp(interface,"wl_shm"))shm=wl_registry_bind(r,name,&wl_shm_interface,1);
    else if(!strcmp(interface,"ext_workspace_manager_v1")){
        workspaces=wl_registry_bind(r,name,&ext_workspace_manager_v1_interface,1);
        ext_workspace_manager_v1_add_listener(workspaces,&manager_listener,NULL);
    } else if(!strcmp(interface,"ext_image_copy_capture_manager_v1"))copier=wl_registry_bind(r,name,&ext_image_copy_capture_manager_v1_interface,1);
    else if(!strcmp(interface,"hyprland_workspace_image_capture_source_manager_v1"))
        sources=wl_registry_bind(r,name,&hyprland_workspace_image_capture_source_manager_v1_interface,1);
}
static void global_remove(void *d,struct wl_registry *r,uint32_t name) {}
static const struct wl_registry_listener registry_listener={.global=global,.global_remove=global_remove};
static void session_size(void *d,struct ext_image_copy_capture_session_v1 *s,uint32_t w,uint32_t h){width=w;height=h;}
static void session_format(void *d,struct ext_image_copy_capture_session_v1 *s,uint32_t f){
    if(f==WL_SHM_FORMAT_XRGB8888 || f==WL_SHM_FORMAT_ARGB8888){format=f;shm_supported=1;}
}
static void session_device(void *d,struct ext_image_copy_capture_session_v1 *s,struct wl_array *a){}
static void session_dmabuf(void *d,struct ext_image_copy_capture_session_v1 *s,uint32_t f,struct wl_array *a){}
static void session_done(void *d,struct ext_image_copy_capture_session_v1 *s){constraints_done=1;}
static void session_stopped(void *d,struct ext_image_copy_capture_session_v1 *s){failed=1;finished=1;}
static const struct ext_image_copy_capture_session_v1_listener session_listener={
    .buffer_size=session_size,.shm_format=session_format,.dmabuf_device=session_device,.dmabuf_format=session_dmabuf,.done=session_done,.stopped=session_stopped};
static void frame_transform(void *d,struct ext_image_copy_capture_frame_v1 *f,uint32_t t){transform=t;}
static void frame_damage(void *d,struct ext_image_copy_capture_frame_v1 *f,int32_t x,int32_t y,int32_t w,int32_t h){}
static void frame_time(void *d,struct ext_image_copy_capture_frame_v1 *f,uint32_t hi,uint32_t lo,uint32_t ns){}
static void frame_ready(void *d,struct ext_image_copy_capture_frame_v1 *f){finished=1;}
static void frame_failed(void *d,struct ext_image_copy_capture_frame_v1 *f,uint32_t reason){
    fprintf(stderr,"workspace-capture: frame failed (%u)\n",reason); failed=1;finished=1;
}
static const struct ext_image_copy_capture_frame_v1_listener frame_listener={
    .transform=frame_transform,.damage=frame_damage,.presentation_time=frame_time,.ready=frame_ready,.failed=frame_failed};
int main(int argc,char **argv){
    if(argc!=2){fprintf(stderr,"usage: workspace-capture WORKSPACE_NAME | --list | --probe\n");return 2;}
    signal(SIGALRM,timeout_handler);alarm(10);
    display=wl_display_connect(NULL);if(!display)die("cannot connect to Wayland");
    struct wl_registry *registry=wl_display_get_registry(display);
    wl_registry_add_listener(registry,&registry_listener,NULL);
    if(wl_display_roundtrip(display)<0)die("registry failed");
    if(!sources || !copier || !workspaces || !shm){fprintf(stderr,"workspace-capture: workspace capture is unavailable\n");return 77;}
    if(!strcmp(argv[1],"--probe")){wl_display_disconnect(display);return 0;}
    if(wl_display_roundtrip(display)<0)die("workspace enumeration failed");
    struct ext_workspace_handle_v1 *selected=NULL;
    for(int i=0;i<entry_count;i++){
        if(entries[i].removed || !entries[i].name)continue;
        if(!strcmp(argv[1],"--list"))printf("%s\n",entries[i].name);
        if(!strcmp(argv[1],entries[i].name))selected=entries[i].handle;
    }
    if(!strcmp(argv[1],"--list")){wl_display_disconnect(display);return 0;}
    if(!selected)die("workspace not found");
    struct ext_image_capture_source_v1 *source=hyprland_workspace_image_capture_source_manager_v1_create_source(sources,selected,
        HYPRLAND_WORKSPACE_IMAGE_CAPTURE_SOURCE_MANAGER_V1_CAPTURE_MODE_EVERYTHING);
    struct ext_image_copy_capture_session_v1 *session=ext_image_copy_capture_manager_v1_create_session(copier,source,0);
    ext_image_copy_capture_session_v1_add_listener(session,&session_listener,NULL);
    while(!constraints_done && !failed)if(wl_display_dispatch(display)<0)die("capture negotiation disconnected");
    if(failed || !shm_supported || !width || !height || width>16384 || height>16384)die("unsupported capture buffer");
    size_t size=(size_t)width*height*4;
    int fd=memfd_create("workspace-capture",MFD_CLOEXEC);if(fd<0 || ftruncate(fd,size)<0)die("buffer allocation failed");
    uint32_t *pixels=mmap(NULL,size,PROT_READ|PROT_WRITE,MAP_SHARED,fd,0);if(pixels==MAP_FAILED)die("buffer mapping failed");
    struct wl_shm_pool *pool=wl_shm_create_pool(shm,fd,size);
    struct wl_buffer *buffer=wl_shm_pool_create_buffer(pool,0,width,height,width*4,format);
    struct ext_image_copy_capture_frame_v1 *frame=ext_image_copy_capture_session_v1_create_frame(session);
    ext_image_copy_capture_frame_v1_add_listener(frame,&frame_listener,NULL);
    ext_image_copy_capture_frame_v1_attach_buffer(frame,buffer);
    ext_image_copy_capture_frame_v1_damage_buffer(frame,0,0,width,height);
    ext_image_copy_capture_frame_v1_capture(frame);
    while(!finished)if(wl_display_dispatch(display)<0)die("frame disconnected");
    if(failed)return 1;
    if(transform!=WL_OUTPUT_TRANSFORM_NORMAL)die("rotated capture is not supported yet");
    printf("P6\n%u %u\n255\n",width,height);
    unsigned char *row=malloc((size_t)width*3);if(!row)die("row allocation failed");
    for(uint32_t y=0;y<height;y++){
        for(uint32_t x=0;x<width;x++){
            uint32_t p=pixels[(size_t)y*width+x];row[x*3]=(p>>16)&255;row[x*3+1]=(p>>8)&255;row[x*3+2]=p&255;
        }
        if(fwrite(row,3,width,stdout)!=width)die("output failed");
    }
    free(row);munmap(pixels,size);close(fd);wl_display_disconnect(display);
    return fflush(stdout)==0?0:1;
}
