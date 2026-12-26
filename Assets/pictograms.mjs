// Layered 24-unit silhouettes. Match the large planes, rear lip and accent
// details of the original Lychee art when viewed at 16–20 UI units.
const bone="#f3ecd4",silver="#a9b9c3",steel="#657784",dark="#394651",red="#ef3842",wine="#ac202d"
const light="#fff9e4",gold="#e1b158",green="#9dceb1",blue="#719ccc"
const shape=(c,d)=>`<path fill="${c}" d="${d}"/>`
const dot=(c,x,y,r)=>`<circle fill="${c}" cx="${x}" cy="${y}" r="${r}"/>`
const rect=(c,x,y,w,h,r=1)=>`<rect fill="${c}" x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}"/>`
const line=(c,d,w=2.6)=>`<path fill="none" stroke="${c}" stroke-width="${w}" d="${d}"/>`
const rotate=(deg,body)=>`<g transform="rotate(${deg} 12 12)">${body}</g>`
const relief=(main,shade=steel)=>`<g transform="translate(0 .85)" fill="${shade}">${main.replace(/(stroke|fill)="#[A-Fa-f\d]{6}"/g,'$1="'+shade+'"')}</g>`+main
const face=(c,symbol)=>dot(c,12,12,10)+symbol
const blank=rect(silver,2,5,20,15,2)
const check="M5 12L10 17L19 7"
const arrow=rect(silver,8,10,14,4)+shape(bone,"M3 11L11 4Q13 3 13 5V19Q13 21 11 20L3 13Q2 12 3 11")
const lens=line(silver,"M14 14L21 21",4)+dot(bone,9.5,9.5,8)+dot(steel,9.5,9.5,5.5)+dot("#90a5b2",10,10,4.6)+line(light,"M6 9Q6 6 10 6",1.5)
const plus=rect(bone,9,2,6,20)+rect(bone,2,9,20,6)+rect(red,10,10,4,4,.4)
const star="M12 2L15 8L22 9L17 14L18 21L12 18L6 21L7 14L2 9L9 8Z"
const blade=shape(wine,"M10 18L2 22L6 14Z")+shape(red,"M7 13L17 3L22 2L20 8L10 17Z")+shape("#ffb7a4","M7 13L17 3L22 2L17 5Z")+line(dark,"M4 12L12 20",2.9)
const gem=shape(blue,"M2 9L7 3H17L22 9L12 22Z")+shape("#bce8fa","M2 9L7 3H11L8 9Z")+shape("#436798","M22 9L12 22L16 9Z")+shape("#81ccde","M8 9H16L12 22Z")+shape(light,"M8 9L12 3L16 9Z")
const person=(x,y,c)=>dot(c,x,y,3)+shape(c,`M${x-5} ${y+10}v-2q0-4 5-4t5 4v2Z`)
const status=(c,d)=>face(c,line(bone,d,2.4))
const blades=rotate(90,blade)+blade
const pin=shape(red,"M12 23C8 18 4 14 4 9A8 8 0 1 1 20 9Q20 15 12 23")+dot(bone,12,9,4)+line("#ff937d","M6 8Q7 4 11 3",1.3)
const hour=shape(silver,"M5 4H19L17 9L14 12L17 15L19 20H5L7 15L10 12L7 9Z")+shape(bone,"M7 5H17L15 9L12 11L9 9ZM7 19L12 14L17 19Z")+shape(red,"M8 7H16L12 11ZM8 19L12 16L16 19Z")+rect(steel,4,2,16,3)+rect(steel,4,19,16,3)
const ring=dot(bone,12,12,10)+dot(silver,12,12,8)
const clock=ring+line(bone,"M12 6V12L16 15",2.4)+dot(light,12,12,1.6)
const note=rect(silver,4,3,16,18,2)+rect(bone,6,4,12,15)+line(steel,"M9 10H15M9 14H13",1.5)+rect(red,9,2,6,4)
const lock=(open)=>line(silver,open?"M7 12V8A5 5 0 0 1 17 7":"M7 12V8A5 5 0 0 1 17 8V12",3)+rect(bone,4,10,16,11,2)+dot(open?green:red,12,14,2)+rect(open?green:red,11,14,2,4)
const mountain=shape(steel,"M1 19L8 7L13 14L17 10L23 19Z")
const drop=shape("#719ccc","M12 1Q20 11 20 15A8 7 0 1 1 4 15Q4 11 12 1")+shape("#9ed9e7","M12 3Q1 17 11 20Z")
const send=shape(bone,"M1 10L23 2L15 22L11 14Z")+shape(silver,"M11 14L23 2L8 12Z")+shape(steel,"M8 12L11 14L8 19Z")
const tag=shape(bone,"M4 3H20V21L12 17L4 21Z")
const mute=rect(silver,2,9,6,7)+shape(bone,"M6 9L13 4V21L6 16Z")
const crisp={
 back:arrow,forward:rotate(180,arrow),find:lens,add:plus,minus:rect(bone,2,9,20,6)+rect(red,10,10,4,4,.4),
 home:rect(bone,5,10,14,11)+shape(silver,"M1 11L12 2L23 11Z")+rect(red,10,14,4,7),
 menu:rect(bone,3,4,18,3)+rect(silver,3,11,18,3)+rect(bone,3,18,13,3),
 grid:rect(bone,3,3,8,8)+rect(red,13,3,8,8)+rect(silver,3,13,8,8)+rect(bone,13,13,8,8),
 list:[5,12,19].map((y,i)=>dot(i===0?red:bone,4,y,1.8)+rect(silver,8,y-1.3,i===2?10:14,2.6)).join(""),
 filter:shape(silver,"M2 4H22L14 13V20L10 22V13Z")+rect(bone,1,3,22,3),
 sliders:line(silver,"M3 6H21M3 12H21M3 18H21",2)+dot(bone,8,6,2.7)+dot(red,16,12,2.7)+dot(bone,10,18,2.7),
 edit:rotate(45,rect(gold,9,4,6,15)+rect(red,9,1,6,4)+rect(bone,9,5,6,2)+shape(bone,"M9 19H15L12 24Z")+rect("#eeca78",9,7,2,12,0)),
 copy:rect(silver,3,3,13,16,2)+rect(bone,8,6,13,16,2)+line(steel,"M11 11H18M11 14H17",1.7),paste:note,
 trash:shape(silver,"M5 8H19L17 21H7Z")+rect(bone,3,5,18,3)+rect(red,9,2,6,3)+line(steel,"M10 11V17M14 11V17",1.4),
 save:shape(steel,"M3 3H17L21 7V21H3Z")+rect(bone,6,3,10,6)+rect(red,12,4,2,4,0)+rect(silver,6,13,12,8),
 pin:rotate(35,shape(bone,"M7 4H17L16 11L20 15H4L8 11Z")+rect(red,6,3,12,3)+shape(silver,"M10 15H14L12 23Z")),
 confirm:line(green,check,3.5),dismiss:line("#e57881","M5 5L19 19M5 19L19 5",3.6),
 "role-support":shape(silver,"M12 2L21 5Q21 16 12 22Q3 16 3 5Z")+rect(bone,6,9,12,4)+rect(bone,10,5,4,12),
 "party-full":person(6,8,silver)+person(18,8,silver)+person(12,5,bone),
 "member-add":person(8,7,bone)+line(green,"M14 9H22M18 5V13",2.7),
 "member-remove":person(8,7,bone)+line(red,"M14 9H22",2.7),
 raid:blades,delve:mountain+shape(silver,"M2 21L6 7L13 3L20 10L22 21Z")+shape(dark,"M8 21V14L12 10L16 14V21Z")+dot(red,12,15,1.5),
 dungeon:shape(silver,"M3 21V10A9 9 0 0 1 21 10V21Z")+shape(dark,"M7 21V11A5 5 0 0 1 17 11V21Z")+rect(bone,10,2,4,6)+rect(red,3,13,4,3),
 keystone:gem+dot(dark,12,9,2.2)+rect(dark,11,9,2,6),quest:face(bone,line(red,"M12 6V13M12 17V17.4",2.8)),
 location:pin,map:shape(bone,"M2 5L9 2L15 5L22 3V19L15 22L9 19L2 21Z")+shape(silver,"M9 2L15 5V22L9 19Z")+dot(red,16,9,3),
 portal:dot(steel,12,11,10)+dot(bone,12,11,8)+dot(blue,12,11,6)+line(light,"M12 15A4 4 0 1 1 15 9L12 11",1.5)+rect(silver,3,19,18,3),
 "status-info":status(blue,"M12 7V7.3M12 11V17"),"status-success":status("#639e81","M6 12L10 16L17 9"),
 "status-error":status(red,"M8 8L16 16M8 16L16 8"),"status-warn":shape(gold,"M12 2L23 21H1Z")+line(dark,"M12 9V14M12 18V18.2",2.5),
 waiting:hour,clock,timer:rect(red,9,1,6,4)+dot(bone,12,13,9)+dot(silver,12,13,7)+line(light,"M12 13L15 9",2),
 calendar:blank+rect(bone,2,8,20,12,1)+rect(red,2,4,20,5)+rect(steel,6,2,2,5)+rect(steel,16,2,2,5)+rect(silver,6,12,4,4)+rect(silver,13,12,4,4),
 lock:lock(false),unlock:lock(true),eye:shape(bone,"M1 12Q12 -3 23 12Q12 27 1 12Z")+dot(silver,12,12,5.4)+dot(dark,12,12,3)+dot(light,14,10,1.3),
 "radio-on":ring+dot(green,12,12,5),"check-on":rect(green,3,3,18,18,4)+line(light,check),
 chat:shape(bone,"M2 4H22V18H11L5 22V18H2Z")+line(silver,"M6 9H18M6 13H13",2),
 whisper:shape(silver,"M2 4H22V18H11L5 22V18H2Z")+[7,12,17].map(x=>dot(bone,x,11,1.4)).join(""),
 mail:blank+shape(bone,"M2 5H22L12 14Z")+dot(red,12,13,2),send,
 announce:rect(steel,6,11,4,10)+rect(silver,3,9,6,6)+shape(bone,"M8 9L20 4V19L8 15Z")+rect(red,18,3,3,17),
 sound:mute+line(silver,"M16 9Q20 12 16 16M19 6Q25 12 19 19",1.8),mute:mute+line(red,"M16 9L22 15M16 15L22 9"),
 bag:line(silver,"M7 10V7A5 5 0 0 1 17 7V10",3)+rect("#c18e60",3,8,18,13,3)+rect(bone,3,8,18,6)+rect(red,10,12,4,5),
 loot:rect("#ad6c42",3,5,18,15,3)+rect(gold,2,10,20,3)+line(bone,"M7 6V19M17 6V19",2)+rect(silver,10,10,4,6),
 coin:dot(bone,12,12,10)+dot(gold,12,12,8)+shape(light,"M12 6L16 12L12 18L8 12Z"),
 potion:dot(silver,12,14,8)+rect(silver,9,3,6,8)+rect(bone,8,2,8,4)+shape(red,"M6 13Q9 11 12 13T18 13A6 6 0 1 1 6 13")+dot(light,9,12,1.6),
 gem,ore:rotate(-20,gem),recipe:note,trophy:tag+shape(gold,star),
 "chart-bars":rect(silver,3,11,5,10)+rect(bone,10,4,5,17)+rect(red,17,8,5,13),
 "chart-pie":face(silver,shape(red,"M13 1A10 10 0 0 1 23 11H13Z")),
 dispel:drop+line(light,"M8 14L11 17L16 11",2),zap:shape(gold,"M14 1L3 14H10L8 23L22 9H15Z"),
 fire:shape(red,"M12 1Q23 11 20 17Q17 23 10 22Q2 20 5 8L9 12Z")+shape(gold,"M13 11Q22 20 12 22Q6 20 13 11"),
 key:line(gold,"M11 13L21 3M17 7L20 10M20 4L22 6",3)+dot(bone,7,16,5)+dot(steel,7,16,2),
 "empty-state":blank+rect(bone,2,13,20,7)+rect(steel,9,12,6,3)
}
crisp["eye-off"]=crisp.eye+line(red,"M4 4L20 20",2.6)
for(const [i,side] of ["left","up","right","down"].entries())crisp["go-"+side]=rotate(i*90,line(bone,"M15 5L8 12L15 19",3.8))
export function pictogram(name,v){
 if(crisp[name])return relief(crisp[name])
 const c=({"damage-up":green,"damage-down":red,"chart-line":green,pulse:red,ban:red,frost:"#aed7e8","ready-check":green})[name]||bone
 const path=v.d||v
 return relief(v.fill?shape(c,path):line(c,path,2.4),steel)
}
