import math,datetime
def sun(jd):
    T=(jd-2451545.0)/36525
    L0=(280.46646+T*(36000.76983+T*0.0003032))%360
    M=357.52911+T*(35999.05029-0.0001537*T)
    e=0.016708634-T*(0.000042037+0.0000001267*T)
    C=math.sin(math.radians(M))*(1.914602-T*(0.004817+0.000014*T))+math.sin(math.radians(2*M))*(0.019993-0.000101*T)+math.sin(math.radians(3*M))*0.000289
    tl=L0+C; om=125.04-1934.136*T
    lam=tl-0.00569-0.00478*math.sin(math.radians(om))
    eps0=23+(26+((21.448-T*(46.815+T*(0.00059-T*0.001813))))/60)/60
    eps=eps0+0.00256*math.cos(math.radians(om))
    dec=math.degrees(math.asin(math.sin(math.radians(eps))*math.sin(math.radians(lam))))
    y=math.tan(math.radians(eps/2))**2
    eot=4*math.degrees(y*math.sin(2*math.radians(L0))-2*e*math.sin(math.radians(M))+4*e*y*math.sin(math.radians(M))*math.cos(2*math.radians(L0))-0.5*y*y*math.sin(4*math.radians(L0))-1.25*e*e*math.sin(2*math.radians(M)))
    return dec,eot
def jd_of(y,m,d,hours_utc):
    if m<=2: y-=1;m+=12
    A=y//100;B=2-A+A//4
    return int(365.25*(y+4716))+int(30.6001*(m+1))+d+B-1524.5+hours_utc/24
def noon_utc(y,m,d,lon):
    t=720-4*lon  # minutes
    for _ in range(3):
        dec,eot=sun(jd_of(y,m,d,t/60)); t=720-4*lon-eot
    return t
def asr_utc(y,m,d,lat,lon,factor=1):
    tn=noon_utc(y,m,d,lon)
    dec,_=sun(jd_of(y,m,d,tn/60))
    t=tn+100
    for _ in range(6):
        dec,eot=sun(jd_of(y,m,d,t/60))
        # altitude at asr
        noon_alt_zen=abs(lat-dec)
        alt=math.degrees(math.atan(1/(factor+math.tan(math.radians(noon_alt_zen)))))
        ha=math.degrees(math.acos((math.sin(math.radians(alt))-math.sin(math.radians(lat))*math.sin(math.radians(dec)))/(math.cos(math.radians(lat))*math.cos(math.radians(dec)))))
        tnoon=720-4*lon-eot
        t=tnoon+4*ha
    return t
def fmt(t,off): 
    t=(t+off*60)%1440; return f"{int(t//60):02d}:{t%60:05.2f}"
import sys
for name,lat,lon,off,(y,m,d) in [("Oslo",59.9139,10.7522,1,(2026,12,1)),("Reykjavik",64.1466,-21.9426,0,(2026,12,1)),("Dubai",25.2048,55.2708,4,(2026,6,21)),("London",51.5074,-0.1278,0,(2026,12,1)),("Cairo",30.0444,31.2357,2,(2026,12,1))]:
    print(name,"asr NOAA-exact(shafi)",fmt(asr_utc(y,m,d,lat,lon),off))

def truth(lat,lon,y,m,d):
    tn=noon_utc(y,m,d,lon)
    def rise_set(angle):
        t=tn
        for _ in range(6):
            dec,eot=sun(jd_of(y,m,d,t/60))
            c=(math.sin(math.radians(-angle))-math.sin(math.radians(lat))*math.sin(math.radians(dec)))/(math.cos(math.radians(lat))*math.cos(math.radians(dec)))
            if abs(c)>1: return None,None
            ha=math.degrees(math.acos(c))
            tnoon=720-4*lon-eot
            t=tnoon-4*ha
        r=t
        t=tn
        for _ in range(6):
            dec,eot=sun(jd_of(y,m,d,t/60))
            c=(math.sin(math.radians(-angle))-math.sin(math.radians(lat))*math.sin(math.radians(dec)))/(math.cos(math.radians(lat))*math.cos(math.radians(dec)))
            ha=math.degrees(math.acos(c)); tnoon=720-4*lon-eot
            t=tnoon+4*ha
        return r,t
    sr,ss=rise_set(0.833)
    return dict(noon=tn,sunrise=sr,sunset=ss,asr1=asr_utc(y,m,d,lat,lon,1),asr2=asr_utc(y,m,d,lat,lon,2))
