"""Local ADB verification helper; not imported or bundled by the app."""
import os, pathlib, re, shutil, subprocess, time, xml.etree.ElementTree as ET
_sdk = pathlib.Path(os.environ.get('ANDROID_HOME') or os.environ.get('ANDROID_SDK_ROOT') or str(pathlib.Path(os.environ.get('LOCALAPPDATA', '')) / 'Android' / 'sdk'))
ADB=[shutil.which('adb') or str(_sdk / 'platform-tools' / 'adb.exe'), '-s', os.environ.get('ANDROID_SERIAL', 'emulator-5554')]
OUT=pathlib.Path('docs/screenshots/phase-9')
def run(*args): return subprocess.check_output(ADB+list(args))
def tap(x,y): run('shell','input','tap',str(x),str(y));time.sleep(.35)
def shot(name): (OUT/(name+'.png')).write_bytes(run('exec-out','screencap','-p'))
def nodes():
    run('shell','uiautomator','dump','/sdcard/receiptify_ui.xml')
    return list(ET.fromstring(run('shell','cat','/sdcard/receiptify_ui.xml')).iter('node'))
def label(n): return n.get('content-desc') or n.get('text') or ''
def bounds(n): return list(map(int,re.findall(r'\d+',n.get('bounds',''))))
def find(name):
    for n in nodes():
        if label(n)==name and n.get('enabled')=='true': return n
    return None
def click(name):
    for attempt in range(3):
        n=find(name)
        if n is not None:
            x,y,r,b=bounds(n);tap((x+r)//2,(y+b)//2);return
        run('shell','input','swipe','390','1350','390','650','350');time.sleep(.3)
    raise RuntimeError('Missing visible control: '+name)
def edit(name,value):
    n=find(name)
    if n is None:
        fields=[x for x in nodes() if x.get('class')=='android.widget.EditText']
        names=['Merchant','Date','Currency','Total','Receipt number'] if len(fields)==5 else ['Service URL','API token']
        if name in names and len(fields)==len(names): n=fields[names.index(name)]
    if n is None:
        for n in nodes():
            if name in n.get('content-desc','') and n.get('class')=='android.widget.EditText': break
        else: raise RuntimeError('Missing field: '+name)
    x,y,r,b=bounds(n);tap((x+r)//2,(y+b)//2)
    run('shell','input','keyevent','123',*(['67']*100))
    run('shell','input','text',value.replace(' ','%s'));time.sleep(.3)
def dismiss(): tap(390,80)
def gallery(column=0):
    click('Choose from gallery');time.sleep(2)
    frames=[n for n in nodes() if label(n).startswith('Photo taken')]
    x,y,r,b=bounds(frames[column]);tap((x+r)//2,(y+b)//2);time.sleep(.5)
def extract(): click('Extract details');time.sleep(3.6)
def confirm(): dismiss();click('Confirm details');time.sleep(.7)
def home(): click('Scan another receipt');time.sleep(.4)
