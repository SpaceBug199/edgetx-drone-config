# reads the FC's received channels over MSP (read only). rcread.py SECONDS: prints a line whenever a channel 5-12 changes
import serial,time,glob,subprocess,sys,struct
p=[d for d in glob.glob('/dev/ttyACM*') if 'Betaflight' in subprocess.run(['udevadm','info','-q','property','-n',d],capture_output=True,text=True).stdout]
if len(p)!=1: sys.exit(f"need one FC, found {p}")
s=serial.Serial(p[0],115200,timeout=0.3,write_timeout=2)
def msp(c):
    s.reset_input_buffer(); s.write(b'$M<\0'+bytes([c,c])); h=s.read(5)
    if len(h)<5 or h[:3]!=b'$M>': return None
    d=s.read(h[3]+1); return d[:-1]
was=None; t0=time.time(); print("columns: seconds, CH5..CH12")
while time.time()-t0<float(sys.argv[1]):
    d=msp(105)
    if not d: print("no answer (still in the CLI?)"); time.sleep(1); continue
    ch=struct.unpack('<%dH'%(len(d)//2),d); a=ch[4:12]
    if was is None or any(abs(x-y)>40 for x,y in zip(a,was)): print(f"{time.time()-t0:6.1f}",a,flush=True); was=a
    time.sleep(0.05)
