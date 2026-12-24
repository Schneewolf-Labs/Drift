"""Equalize the Sound recording in the frequency domain, retaining its phases."""
import array, ctypes as c, glob, math, wave

dsp=c.CDLL('/System/Library/Frameworks/Accelerate.framework/Accelerate')
class Split(c.Structure):
    _fields_=[('real',c.c_void_p),('imag',c.c_void_p)]
dsp.vDSP_create_fftsetup.restype=c.c_void_p
power=20
n=1<<power
setup=c.c_void_p(dsp.vDSP_create_fftsetup(power,0))
def fft(x,y,d):
    z=Split(x.buffer_info()[0],y.buffer_info()[0])
    dsp.vDSP_fft_zip(setup,c.byref(z),1,power,d)
with wave.open(glob.glob('Originals/*.wav')[0]) as source:
    assert source.getparams()[:3]==(2,2,48000)
    data=array.array('h',source.readframes(66*48000))
def write(name,channels,rms):
    a=[s for pair in zip(*channels) for s in pair]
    gain=min(rms/(sum(v*v for v in a)/len(a))**.5,27000/max(map(abs,a)))
    with wave.open('Drift/'+name+'.wav','wb') as f:
        f.setparams((2,2,48000,0,'NONE',''))
        f.writeframes(array.array('h',(round(v*gain) for v in a)).tobytes())
def loop(offset,length):
    a=array.array('f',data[offset:offset+2*(length+48000):2])
    for i in range(48000):
        t=i*math.pi/96000
        a[i]=a[i]*math.sin(t)+a[length+i]*math.cos(t)
    return a[:length]
rain=[loop(48000*42+i,48000*43) for i in range(2)]
write('Rain',rain,3000)
for name,slope,level in [('White',0,1800),('Pink',.5,2700),('Brown',1,3600)]:
    channels=[]
    for j in range(2):
        x= array.array('f',data[96000+j:96000+j+n*2:2])
        y=array.array('f',[0])*n
        fft(x,y,1)
        # Disperse short transients with a phase-only filter before looping.
        for i in range(n):
            hz=min(i,n-i)*48000/n
            mag=math.hypot(x[i],y[i])
            scale=0 if not mag or hz<45 or hz>17500 else min(1,(hz-45)/35,(17500-hz)/2500)*hz**(-slope)/mag
            k=min(i,n-i)
            phase=math.pi*(k*k%n)/n*(1 if i<n//2 else -1)
            a,b=scale*math.cos(phase),scale*math.sin(phase)
            x[i],y[i]=a*x[i]-b*y[i],b*x[i]+a*y[i]
        fft(x,y,-1)
        channels.append(x)
    write(name,channels,level)
