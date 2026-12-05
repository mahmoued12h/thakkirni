import json,time,urllib.request,urllib.parse
# name, lat, lon, tz, cc, aladhan method id, our method enum name
cities=[
("Cairo",30.0444,31.2357,"Africa/Cairo","EG",5,"egyptian"),
("Giza",30.0131,31.2089,"Africa/Cairo","EG",5,"egyptian"),
("Makkah",21.4225,39.8262,"Asia/Riyadh","SA",4,"ummAlQura"),
("Riyadh",24.7136,46.6753,"Asia/Riyadh","SA",4,"ummAlQura"),
("London",51.5074,-0.1278,"Europe/London","GB",3,"muslimWorldLeague"),
("New York",40.7128,-74.0060,"America/New_York","US",2,"northAmerica"),
("Toronto",43.6532,-79.3832,"America/Toronto","CA",2,"northAmerica"),
("Jakarta",-6.2088,106.8456,"Asia/Jakarta","ID",20,"indonesian"),
("Kuala Lumpur",3.1390,101.6869,"Asia/Kuala_Lumpur","MY",17,"singapore"),
("Karachi",24.8607,67.0011,"Asia/Karachi","PK",1,"karachi"),
("Istanbul",41.0082,28.9784,"Europe/Istanbul","TR",13,"turkiye"),
("Dubai",25.2048,55.2708,"Asia/Dubai","AE",16,"dubai"),
("Casablanca",33.5731,-7.5898,"Africa/Casablanca","MA",21,"morocco"),
("Sydney",-33.8688,151.2093,"Australia/Sydney","AU",3,"muslimWorldLeague"),
("Johannesburg",-26.2041,28.0473,"Africa/Johannesburg","ZA",3,"muslimWorldLeague"),
("Paris",48.8566,2.3522,"Europe/Paris","FR",12,"france"),
("Moscow",55.7558,37.6173,"Europe/Moscow","RU",14,"russia"),
("Doha",25.2854,51.5310,"Asia/Qatar","QA",10,"qatar"),
("Algiers",36.7538,3.0588,"Africa/Algiers","DZ",19,"algerian"),
("Amman",31.9454,35.9284,"Asia/Amman","JO",23,"jordan"),
("Tehran",35.6892,51.3890,"Asia/Tehran","IR",7,"tehran"),
("Kuwait City",29.3759,47.9774,"Asia/Kuwait","KW",9,"kuwait"),
("Oslo",59.9139,10.7522,"Europe/Oslo","NO",3,"muslimWorldLeague"),
("Reykjavik",64.1466,-21.9426,"Atlantic/Reykjavik","IS",3,"muslimWorldLeague"),
("Stockholm",59.3293,18.0686,"Europe/Stockholm","SE",3,"muslimWorldLeague"),
("Sao Paulo",-23.5505,-46.6333,"America/Sao_Paulo","BR",3,"muslimWorldLeague"),
("Los Angeles",34.0522,-118.2437,"America/Los_Angeles","US",2,"northAmerica"),
("Dhaka",23.8103,90.4125,"Asia/Dhaka","BD",1,"karachi"),
("Lagos",6.5244,3.3792,"Africa/Lagos","NG",3,"muslimWorldLeague"),
("Wellington",-41.2866,174.7756,"Pacific/Auckland","NZ",3,"muslimWorldLeague"),
]
dates=[(2026,12,1),(2026,6,21),(2026,3,29),(2026,10,25),(2026,3,20)]
hl={"Oslo":None,"Reykjavik":None,"Stockholm":None}
out=[]
for c in cities:
  for (y,m,d) in dates:
    for school in (0,1) if c[0] in("Cairo","London","Karachi") else (0,):
      q=dict(latitude=c[1],longitude=c[2],method=c[5],timezonestring=c[3],school=school)
      q['latitudeAdjustmentMethod']=2 if abs(c[1])>48 or c[1]>48 else 1
      url=f"https://api.aladhan.com/v1/timings/{d:02d}-{m:02d}-{y}?"+urllib.parse.urlencode(q)
      for k in range(4):
        try:
          r=json.load(urllib.request.urlopen(url,timeout=30)); break
        except Exception as e:
          time.sleep(2); r=None
      if not r: print("FAIL",c[0],y,m,d); continue
      t=r['data']['timings']
      out.append(dict(city=c[0],lat=c[1],lon=c[2],tz=c[3],method=c[6],school=school,y=y,m=m,d=d,
        t={k:t[k][:5] for k in("Fajr","Sunrise","Dhuhr","Asr","Maghrib","Isha")}, meta=r['data']['meta']['method']['name']))
      time.sleep(0.25)
json.dump(out,open('ref.json','w'),indent=0)
print(len(out))
