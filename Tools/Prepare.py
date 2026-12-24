"""Trim and crossfade the original rain recording for the app."""
import array, glob, math, wave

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
