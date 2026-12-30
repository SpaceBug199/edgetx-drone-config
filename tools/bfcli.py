# Bounded Betaflight CLI helper: python3 bfcli.py "cmd1" "cmd2" ... [--save]   (without --save nothing is kept: exit reboots the FC)
import serial,time,glob,subprocess,sys
ports=[d for d in glob.glob('/dev/ttyACM*') if 'Betaflight' in subprocess.run(['udevadm','info','-q','property','-n',d],capture_output=True,text=True).stdout]
if len(ports)!=1: sys.exit(f"need exactly one Betaflight FC, found {ports}")
s=serial.Serial(ports[0],115200,timeout=0.2,write_timeout=2)
def until_prompt(limit=6.0):
    t0=time.time(); buf=b''
    while time.time()-t0<limit:
        try: d=s.read(4096)
        except Exception: break
        if d: buf+=d; t0=max(t0,time.time()-limit+2)
        if not d and buf.endswith(b'\n# '): return buf.decode(errors='replace'),True
    return buf.decode(errors='replace'),False
time.sleep(0.5); s.reset_input_buffer(); s.write(b'#'); out,ok=until_prompt(3)
if not ok: s.write(b'\n'); out,ok=until_prompt(3)   # already in the CLI
if not ok: sys.exit("no CLI prompt: "+out[-80:])
bad=False
for c in [a for a in sys.argv[1:] if a!='--save']:
    s.write((c+'\n').encode()); out,ok=until_prompt()
    print(f"@@ {c}"); print('\n'.join(l for l in out.replace('\r','').split('\n')[1:] if l.strip() and l.strip()!='#'),flush=True)
    if '###ERROR' in out.upper().replace(' ','') or 'INVALID' in out.upper(): bad=True; print("!! error reply")
    if not ok: sys.exit("stopped, NOT saved: no prompt after "+c)
if bad and '--save' in sys.argv: print("NOT SAVED because of errors")
try: s.write(b'save\n' if '--save' in sys.argv and not bad else b'exit\n'); time.sleep(1)
except Exception: pass
