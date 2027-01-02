#!/usr/bin/env python3
"""Pixel test in an isolated Hyprland session; never dispatches to the live desktop.

python3 test_capture.py --hyprland /nix/store/...-hyprland/bin/Hyprland \
    --capture /nix/store/...-workspace-capture/bin/workspace-capture
Requires foot, grim, dbus-run-session and the user's systemd manager.
"""
import argparse
import json
import os
from pathlib import Path
import signal
import subprocess
import sys
import tempfile
import time
import uuid


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--hyprland', required=True)
    parser.add_argument('--capture', required=True)
    args = parser.parse_args()
    ctl = str(Path(args.hyprland).with_name('hyprctl'))
    unit = 'workspace-capture-check-'+uuid.uuid4().hex[:8]
    # Keep the runtime path short: Wayland/IPC Unix socket paths have a 108-byte limit.
    with tempfile.TemporaryDirectory(prefix='hc', dir='/tmp') as temp:
        root = Path(temp)
        runtime = root/'r'; runtime.mkdir(mode=0o700)
        env = os.environ.copy()
        parent_display = env.get('WAYLAND_DISPLAY', '')
        if not parent_display.startswith('/'):
            parent_display = str(Path(env['XDG_RUNTIME_DIR'])/parent_display)
        env.update(XDG_RUNTIME_DIR=str(runtime), WAYLAND_DISPLAY=parent_display,
                   XDG_CONFIG_HOME=str(root/'config'), XDG_CACHE_HOME=str(root/'cache'), XDG_STATE_HOME=str(root/'state'), AQ_DRM_DEVICES='/dev/null')
        env.pop('HYPRLAND_INSTANCE_SIGNATURE', None)
        config = root/'hyprland.lua'
        config.write_text('''hl.config({ general={border_size=0,gaps_in=0,gaps_out=0}, animations={enabled=false},
 misc={disable_hyprland_logo=true,disable_splash_rendering=true},
 decoration={rounding=0,blur={enabled=false},shadow={enabled=false}} })
hl.monitor({output='',mode='800x600@60',position='auto',scale=1})
hl.window_rule({match={class='^capture-public$'},workspace='1 silent',float=true,no_anim=true})
hl.window_rule({match={class='^capture-private$'},workspace='special:private silent',no_anim=true,no_screen_share=true})
''')
        painter = root/'paint.py'
        painter.write_text('''import pathlib,sys,time
p=pathlib.Path(sys.argv[1]);previous=None
sys.stdout.write('\\x1b[?25l');sys.stdout.flush()
while True:
 c=p.read_text().strip()
 if c!=previous:
  r,g,b=(int(c[i:i+2],16) for i in (0,2,4))
  sys.stdout.write(f'\\x1b[48;2;{r};{g};{b}m\\x1b[2J\\x1b[H');sys.stdout.flush();previous=c
 time.sleep(.05)
''')
        clients = []
        try:
            command = ['systemd-run','--user','--collect','--unit='+unit,'env','-u','HYPRLAND_INSTANCE_SIGNATURE']
            command += [k+'='+env[k] for k in ('PATH','HOME','XDG_RUNTIME_DIR','WAYLAND_DISPLAY','XDG_CONFIG_HOME','XDG_CACHE_HOME','XDG_STATE_HOME','AQ_DRM_DEVICES')]
            command += ['dbus-run-session','--',args.hyprland,'-c',str(config)]
            subprocess.run(command,check=True,capture_output=True)
            deadline = time.monotonic()+15
            while time.monotonic()<deadline:
                sockets = list((runtime/'hypr').glob('*/.socket.sock'))
                if sockets: break
                time.sleep(.1)
            else: raise RuntimeError('Isolated compositor did not start; inspect journalctl --user -u '+unit)
            env['HYPRLAND_INSTANCE_SIGNATURE'] = sockets[0].parent.name
            env['WAYLAND_DISPLAY'] = next(runtime.glob('wayland-*')).name.removesuffix('.lock')
            def call(*argv):
                return subprocess.run(argv,env=env,check=True,capture_output=True,timeout=15).stdout
            def lua(code):
                value = call(ctl,'eval',code).strip()
                if value != b'ok': raise RuntimeError(value.decode())
            monitor = json.loads(call(ctl,'-j','monitors'))[0]
            width,height = monitor['width'],monitor['height']
            for cls,color in (('capture-public','00ff00'),('capture-private','ff0000')):
                color_file=root/(cls+'.color');color_file.write_text(color)
                clients.append(subprocess.Popen(['foot','--app-id='+cls,'--override=colors-dark.alpha=1',
                    '--override=main.pad=0x0','--override=colors-dark.background='+color,sys.executable,str(painter),str(color_file)],
                    env=env,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,start_new_session=True))
            deadline=time.monotonic()+5
            while time.monotonic()<deadline:
                visible=json.loads(call(ctl,'-j','clients'))
                if {'capture-public','capture-private'} <= {w['class'] for w in visible}: break
                time.sleep(.1)
            else: raise RuntimeError('Test windows did not map')
            lua(f'hl.dispatch(hl.dsp.window.resize({{window="class:capture-public",x={width},y={height},relative=false}}))')
            lua('hl.dispatch(hl.dsp.window.move({window="class:capture-public",x=0,y=0,relative=false}))')
            time.sleep(.15)
            def pixel(raw):
                magic,size,maximum,data=raw.split(b'\n',3)
                w,h=map(int,size.split());assert magic==b'P6' and maximum==b'255' and len(data)==w*h*3
                pos=((h//2)*w+w//2)*3
                return tuple(data[pos:pos+3])
            def capture(): return pixel(call(args.capture,'1'))
            def monitor_pixel(): return pixel(call('grim','-t','ppm','-o',monitor['name'],'-'))
            def green(p): assert p[1]>240 and p[0]<10 and p[2]<10,p
            green(capture())
            lua('hl.dispatch(hl.dsp.workspace.toggle_special("private"))');time.sleep(.15)
            assert max(monitor_pixel()) < 10
            green(capture())
            print('PASS: special workspace masks monitor capture; workspace capture shows the public content underneath',flush=True)
            lua('hl.dispatch(hl.dsp.focus({workspace=2}))');time.sleep(.15)
            green(capture());(root/'capture-public.color').write_text('0000ff');time.sleep(.15)
            p=capture();assert p[2]>240 and p[0]<10 and p[1]<10,p
            print('PASS: selected public workspace keeps updating while another workspace is active',flush=True)
            (root/'capture-public.color').write_text('00ff00')
            lua('hl.dispatch(hl.dsp.focus({workspace=1}))')
            lua('hl.dispatch(hl.dsp.window.move({window="class:capture-private",workspace=1}))');time.sleep(.15)
            green(capture())
            print('PASS: protected window on the shared workspace is omitted without a black box',flush=True)
        finally:
            for process in clients:
                if process.poll() is None:
                    os.killpg(process.pid,signal.SIGKILL);process.wait()
            subprocess.run(['systemctl','--user','kill','--signal=SIGKILL','--kill-whom=all',unit],capture_output=True)
            subprocess.run(['systemctl','--user','stop',unit],capture_output=True,timeout=5)


if __name__=='__main__': main()
