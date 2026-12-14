/* Rendering only. Physics, visibility checks, rounds, input and AI live in Dart. */
(() => {
'use strict';
let audio, tuneTime=0, tuneNote=0;
function sound(list, music, time){
  try {
    if(!audio && (list.length||music))audio=new (window.AudioContext||window.webkitAudioContext)();
    if(!audio)return;
    if(audio.state==='suspended' && list.length)audio.resume();
    const note=(f,d,v,at=0,w='sine',end=f)=>{
      let t=audio.currentTime+at,o=audio.createOscillator(),g=audio.createGain();
      o.type=w;o.frequency.value=f;o.frequency.exponentialRampToValueAtTime(end,t+d);
      g.gain.setValueAtTime(0,t);g.gain.linearRampToValueAtTime(v,t+.01);
      g.gain.exponentialRampToValueAtTime(.0001,t+d);
      o.connect(g);g.connect(audio.destination);o.start(t);o.stop(t+d+.03);
    };
    for(let s of list){
      if(s==='kite'){note(784,.2,.075);note(1174,.33,.06,.09);note(1568,.34,.045,.18)}
      if(s==='dash'){note(230,.4,.06,0,'triangle',980);note(195,.42,.025,.025,'triangle',830)}
      if(s==='step')note(108,.085,.035,0,'sine',46);
      if(s==='jump')note(290,.23,.075,0,'sine',790);
      if(s==='tap')note(640,.11,.055);
      if(s==='alert'){note(480,.17,.054);note(380,.23,.06,.16)}
      if(s==='scan'){note(480,.35,.075,0,'sine',1100);note(880,.3,.04,.23)}
      if(s==='start'||s==='tag'||s==='win'||s==='lose'){
        (s==='win'?[392,523,659,784,1046]:s==='lose'?[392,330,261,186]:[523,784,988])
          .forEach((n,i)=>note(n,.42,.085,.12*i,'triangle'));
      }
    }
    if(time<tuneTime-1)tuneTime=0;
    if(music && time>=tuneTime){
      const melody=[392,0,523,659,0,587,523,0,440,493,0,392,330,0,294,0];
      let n=melody[tuneNote%16];if(n)note(n,.52,.022,0,'triangle');
      if(tuneNote%4===0)note([130.81,146.83,110,98][(tuneNote/4)%4],1.6,.033);
      tuneTime=time+.38;tuneNote++;
    }
  } catch(_){}
}
let send,activeCanvas,release;
window.addEventListener('pointerdown',()=>{if(audio)audio.resume()},{passive:true,capture:true});
window.drawLane = str => { if(!send||!activeCanvas.isConnected)return false; send(JSON.parse(str));return true; };
window.mountLane = canvas => {
  const T=window.THREE;if(!T)return false;
  if(release)release();
  activeCanvas=canvas;
  const r=new T.WebGLRenderer({canvas,alpha:false,antialias:true,powerPreference:'high-performance'});
  r.outputColorSpace=T.SRGBColorSpace;
  const scene=new T.Scene(),cam=new T.PerspectiveCamera(60,1,.035,60);
  let day=false, grid, modelRoot, lastKey='', seed=31;
  const rand=()=>{seed=(seed*16807)%2147483647;return seed/2147483647};
  const group=(p,x=0,y=0,z=0)=>{const g=new T.Group();g.position.set(x,y,z);p.add(g);return g};
  const cube=new T.BoxGeometry(), orb=new T.SphereGeometry(.5,12,8), leaf=new T.IcosahedronGeometry(.5,0),
    rod=new T.CylinderGeometry(.5,.5,1,10),cone=new T.CylinderGeometry(.02,.5,1,12);
  const mats=new Map();
  function paint(c){
    if(typeof c==='object')return c;
    if(!mats.has(c))mats.set(c,new T.MeshLambertMaterial({color:c}));
    return mats.get(c);
  }
  const lamp=new T.MeshBasicMaterial({color:0xffeea4});
  function obj(parent,shape,c,x,y,z,w,h,d){
    const m=new T.Mesh(shape,paint(c));m.position.set(x,y,z);m.scale.set(w,h,d);parent.add(m);return m;
  }
  function box(p,...a){return obj(p,cube,...a)}
  function ball(p,...a){return obj(p,orb,...a)}
  function pipe(p,col,a,b,width){
    let va=new T.Vector3(...a),vb=new T.Vector3(...b);
    const m=obj(p,rod,col,(a[0]+b[0])/2,(a[1]+b[1])/2,(a[2]+b[2])/2,width,va.distanceTo(vb),width);
    m.quaternion.setFromUnitVectors(new T.Vector3(0,1,0),vb.sub(va).normalize());return m;
  }
  // Bake scenery into two indexed vertex-colour meshes. No per-brick draw calls.
  function bake(root){
    root.updateMatrixWorld(true);
    const parts=[[],[]], batched=group(scene);
    root.traverse(o=>{if(o.isMesh)parts[o.material===lamp?1:0].push(o)});
    parts.forEach((arr,lit)=>{
      let count=0,n=0;
      for(let o of arr){count+=o.geometry.attributes.position.count;n+=o.geometry.index?o.geometry.index.count:o.geometry.attributes.position.count;}
      let pos=new Float32Array(count*3),norm=new Float32Array(count*3),colors=new Float32Array(count*3),index=new Uint32Array(n),base=0,ptr=0;
      const v=new T.Vector3(),nm=new T.Matrix3();
      for(let o of arr){
        const g=o.geometry,c=o.material.color,a=g.attributes.position;
        nm.getNormalMatrix(o.matrixWorld);
        for(let j=0;j<a.count;j++){
          let i=(base+j)*3;
          v.fromBufferAttribute(a,j).applyMatrix4(o.matrixWorld);v.toArray(pos,i);
          const ao=lit?1:.76+.24*Math.min(1,v.y*2);
          v.fromBufferAttribute(g.attributes.normal,j).applyNormalMatrix(nm);v.toArray(norm,i);
          colors[i]=c.r*ao;colors[i+1]=c.g*ao;colors[i+2]=c.b*ao;
        }
        if(g.index){for(let k of g.index.array)index[ptr++]=k+base}
        else for(let j=0;j<a.count;j++)index[ptr++]=base+j;
        base+=a.count;
      }
      const geometry=new T.BufferGeometry();
      geometry.setAttribute('position',new T.BufferAttribute(pos,3));geometry.setAttribute('normal',new T.BufferAttribute(norm,3));
      geometry.setAttribute('color',new T.BufferAttribute(colors,3));geometry.setIndex(new T.BufferAttribute(index,1));
      let mat=lit?new T.MeshBasicMaterial({vertexColors:true}):new T.MeshLambertMaterial({vertexColors:true});
      batched.add(new T.Mesh(geometry,mat));
    });
    return batched;
  }
  const sky=new T.HemisphereLight(0xffedff,0xf8bba0,1.6),sun=new T.DirectionalLight(0xffe4ab,1.7);
  sun.position.set(5,8,3);scene.add(sky,sun);
  const fill=new T.DirectionalLight(0x8fdafc,.95);fill.position.set(-5,2,-4);scene.add(fill);
  const globe=new T.Mesh(new T.SphereGeometry(42,30,18),new T.ShaderMaterial({
    side:T.BackSide,depthWrite:false,uniforms:{day:{value:0}},
    vertexShader:'varying float h; void main(){h=position.y/42.;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
    fragmentShader:'uniform float day; varying float h;void main(){vec3 low=mix(vec3(.98,.51,.48),vec3(.92,.95,1.),day);vec3 high=mix(vec3(.10,.10,.40),vec3(.12,.58,1.),day);gl_FragColor=vec4(mix(low,high,smoothstep(-.04,.48,h)),1.);}'
  }));scene.add(globe);
  function tex(n,draw){
    let c=document.createElement('canvas');c.width=c.height=n;draw(c.getContext('2d'),n);
    let m=new T.CanvasTexture(c);m.colorSpace=T.SRGBColorSpace;m.anisotropy=Math.min(4,r.capabilities.getMaxAnisotropy());return m;
  }
  function decal(p,map,x,z,w,h,opacity=1){
    let plane=new T.Mesh(new T.PlaneGeometry(w,h),new T.MeshBasicMaterial({map,transparent:true,depthWrite:false,opacity}));
    plane.position.set(x,.008,z);plane.rotation.x=-Math.PI/2;p.add(plane);return plane;
  }
  const shadow=tex(64,c=>{let g=c.createRadialGradient(32,32,7,32,32,32);g.addColorStop(0,'#141632ce');g.addColorStop(1,'#16102800');c.fillStyle=g;c.fillRect(0,0,64,64)});
  const shoe=tex(128,c=>{
    c.shadowColor='#21ffe9';c.shadowBlur=15;
    c.fillStyle='#d3fffc';c.beginPath();c.ellipse(64,41,23,32,.16,0,7);c.fill();
    c.beginPath();c.ellipse(62,93,19,15,0,0,7);c.fill();
    c.fillStyle='#2edccb';for(let i=0;i<4;i++)c.fillRect(50,24+i*12,26,5);
  });
  const trails=Array.from({length:9},()=>decal(scene,shoe,0,0,.45,.55));
  const houses=[0xdb675f,0x26a6aa,0xe5984e,0xc87896,0x7189d0,0xf3b95f];
  const trim=0xffeab6, wood=0x844334, dark=0x302742;
  function facade(p,x,z,angle,w,h,color,door){
    const g=group(p,x,0,z);g.rotation.y=angle;
    box(g,color,0,h/2,-.48,w,h,.96);
    box(g,0x783f4e,0,.084,.012,w,.168,.058);
    box(g,trim,0,h-.1,.01,w,.092,.115);
    box(g,0x733b55,0,h+.012,-.43,w+.09,.14,1.26);
    for(let side of [-1,1])box(g,trim,side*(w/2-.054),h/2,.022,.075,h,.063);
    const count=Math.max(1,Math.floor(w/1.02));
    for(let j=0;j<count;j++){
      let xx=(j+.5)*w/count-w/2;
      for(let level=0;level<h-1.1;level+=1.52){
        if(door&&j==0&&level==0){
          box(g,trim,xx,.675,.04,.76,1.35,.07);box(g,0x155064,xx,.637,.086,.66,1.27,.055);
          for(let i=-2;i<=2;i++)box(g,0x247477,xx+i*.12,.64,.118,.10,1.16,.02);
          box(g,lamp,xx+.18,.58,.17,.07,.07,.07);
        } else {
          let y=level+.85;
          box(g,0x27465c,xx,y,.035,.67,.78,.077);
          box(g,day?0x92d1e1:lamp,xx,y,.082,.545,.65,.024);
          box(g,wood,xx,y,.103,.045,.67,.037);box(g,wood,xx,y,.105,.56,.045,.037);
          box(g,trim,xx,y-.396,.05,.77,.073,.23);
          for(let side of [-1,1])box(g,0x167579,xx+side*.37,y,.086,.132,.76,.06);
        }
      }
    }
    if(door){
      for(let a=0;a<10;a++){
        let xx=(a+.5)*w/10-w/2,clr=a%2?0xffe5b5:0xe64a3f;
        box(g,clr,xx,1.52,.18,w/10,.067,.57).rotation.x=.34;
        box(g,clr,xx,1.375,.44,w/10,.15,.05);
      }
      box(g,wood,.3,.27,.24,.91,.54,.34);
      for(let i=0;i<7;i++)obj(g,leaf,i%2?0xffab16:0x8eb639,.30+(i-3)*.11,.59,.24,.14,.15,.14);
    }
  }
  function tree(p,x,z){
    obj(p,rod,0x99543c,x,.77,z,.36,1.55,.36);
    for(let j=0;j<7;j++){
      let a=j*2.4,y=1.38+rand()*1.17;
      obj(p,leaf,[0x177266,0x42884d,0x77af45,0x3b9962][j%4],x+.45*Math.sin(a),y,z+.44*Math.cos(a),1.28,1.2,1.34);
    }
    box(p,wood,x,.2,z,.94,.4,.94);box(p,0xffbc7e,x,.42,z,.98,.09,.98);
  }
  function crate(p,x,z){
    box(p,0x643523,x,.45,z,.95,.9,.95);
    for(let j=0;j<4;j++){
      box(p,j%2?0xce7738:0xb96332,x,.13+.226*j,z,.98,.19,.98);
    }
    for(const a of [-1,1])for(const b of [-1,1]){
      box(p,0xf4ab55,x+a*.455,.46,z+b*.455,.11,.94,.11);
    }
    for(let i=0;i<9;i++)obj(p,leaf,i%3?0xffb714:0x9ec63b,x+(i%3-1)*.26,.955,z+(Math.floor(i/3)-1)*.24,.24,.21,.22);
  }
  function rickshaw(p,x,z){
    const g=group(p,x,0,z+.5);
    const green=0x07835d,yellow=0xffb419;
    box(g,green,0,.4,.06,.95,.48,1.63);
    box(g,yellow,0,.6,.06,.96,.12,1.64);
    box(g,0x164c54,0,.89,.12,.82,.25,.7);
    box(g,green,0,.93,-.716,.95,.65,.1);
    box(g,0x36516b,0,.96,.801,.815,.48,.04);
    box(g,yellow,0,1.27,.04,1,.18,1.67);
    box(g,lamp,0,.485,.884,.32,.175,.056);
    box(g,0xf5d084,0,.236,.89,.96,.045,.05);
    for(let j of [-1,1]){
      box(g,yellow,j*.428,.93,.788,.077,.67,.105);
      box(g,yellow,j*.428,.926,-.4,.071,.67,.08);
      obj(g,rod,dark,j*.41,.202,-.493,.404,.163,.404).rotation.z=Math.PI/2;
      obj(g,rod,trim,j*.498,.202,-.493,.211,.026,.211).rotation.z=Math.PI/2;
    }
    obj(g,rod,dark,0,.18,.796,.36,.135,.36).rotation.z=Math.PI/2;
  }
  function bicycle(p,x,z){
    const g=group(p,x,0,z);
    for(let s of [-1,1]){
      const t=new T.TorusGeometry(.241,.023,5,21);
      obj(g,t,dark,s*.431,.25,0,1,1,1);
      for(let j=0;j<5;j++){
        let u=Math.cos(j*.63)*.23,v=Math.sin(j*.63)*.23;
        pipe(g,trim,[s*.431-u,.25-v,0],[s*.431+u,.25+v,0],.006);
      }
    }
    for(const [a,b] of [[[.43,.25],[.35,.86]],[[-.43,.25],[-.15,.64]],[[-.43,.25],[0,.25]],[[0,.25],[-.164,.75]],[[0,.25],[.37,.64]],[[-.15,.64],[.37,.64]]]){
      pipe(g,0x20c9af,[a[0],a[1],0],[b[0],b[1],0],.038);
    }
    box(g,dark,-.16,.755,0,.22,.05,.085);box(g,dark,.34,.86,0,.055,.042,.245);
  }
  // A two-cell fair stall. The actual collision grid is shared with Dart.
  function stall(p,x,z){
    const g=group(p,x+.5,0,z);
    const fabric=[0xd6215a,0x037d99,0x6438af,0xea5631][(x+z)%4];
    box(g,wood,0,.36,0,1.99,.71,.97);
    box(g,fabric,0,.41,0,2,.52,1);
    box(g,trim,0,.68,0,2.03,.06,1.02);
    box(g,trim,0,.14,0,2.03,.03,1.01);
    for(let k of [-1,1]){
      for(let j of [-1,1])obj(g,rod,wood,k*.89,1.08,j*.37,.065,1.65,.065);
      for(let j=-3;j<=3;j++){
        box(g,0xffcb50,j*.268,.405,k*.51,.15,.15,.027).rotation.z=Math.PI*.25;
      }
    }
    for(let j=0;j<10;j++){
      let c=j%2?fabric:0xffe3a1,xx=(j-4.5)*.218;
      for(let a of [-1,1]){
        box(g,c,xx,1.92,a*.305,.219,.078,.71).rotation.x=a*.428;
        box(g,c,xx,1.733,a*.625,.218,.148,.056);
        obj(g,leaf,c,xx,1.669,a*.625,.24,.15,.065);
      }
      obj(g,leaf,lamp,xx,1.64,.421,.072,.129,.075);
    }
    for(let i=0;i<24;i++){
      let c=[0xff7332,0xf5b228,0xc02545,0x71bf56][Math.floor(i%8/2)];
      obj(g,leaf,c,((i%8)-3.5)*.204,.805+(i%3)*.018,(Math.floor(i/8)-1)*.235,.23,.212,.238);
    }
    obj(g,rod,wood,0,1.33,-.135,.049,1.23,.049);
  }
  // Collectibles use a two-sided folded sail and a fluttering tail.
  function kite(){
    let g=group(scene);
    let geo=new T.BufferGeometry();
    const points=[0,.324,0,-.254,.065,0,0,.046,.065, .254,.065,0,0,.324,0,0,.046,.065,
      0,.046,.065,-.254,.065,0,0,-.286,0, 0,-.286,0,.254,.065,0,0,.046,.065];
    geo.setAttribute('position',new T.Float32BufferAttribute(points,3));
    let cols=[];for(const c of [0xffdd3a,0xff7433,0xff9823,0xffe669]){
      const v=new T.Color(c);for(let k=0;k<3;k++)cols.push(v.r,v.g,v.b);
    }
    geo.setAttribute('color',new T.Float32BufferAttribute(cols,3));
    obj(g,geo,new T.MeshBasicMaterial({side:T.DoubleSide,vertexColors:true}),0,0,0,1,1,1);
    const tail=group(g,0,-.262,0);
    pipe(tail,lamp,[0,0,0],[.018,-.223,0],.015);
    for(const side of [-1,1]){
      obj(tail,cone,lamp,side*.038,-.177,0,.083,.09,.08).rotation.z=side*Math.PI/2;
    }
    const ring=new T.Mesh(new T.RingGeometry(.273,.284,36),new T.MeshBasicMaterial({color:0xffc448,side:T.DoubleSide,transparent:true,opacity:.81}));
    ring.rotation.x=-Math.PI*.5;scene.add(ring);
    return {g,tail,ring};
  }
  const gifts=Array.from({length:5},kite);
  let smoothBack=2.23,previous=0,eco=false;
  function build(data){
    day=data.day;grid=data.map;seed=1254;
    if(modelRoot){
      modelRoot.traverse(m=>{if(m.isMesh){m.geometry.dispose();if(m.material.map)m.material.map.dispose();m.material.dispose();}});
      scene.remove(modelRoot);
    }
    globe.material.uniforms.day.value=day?1:0;
    sky.color.set(day?0xfffaff:0xb2bdff);sky.groundColor.set(day?0xffdbc5:0xcf8e91);
    sky.intensity=day?1.88:1.41;sun.intensity=day?1.98:1.51;
    scene.fog=new T.FogExp2(day?0xf9dfbe:0x8f78b0,day?.031:.045);
    const p=new T.Group();
    for(let i=0;i<4;i++){
      let wall=group(p,12,0,12);wall.rotation.y=i*Math.PI/2;
      for(let j=-11;j<12;j+=2)facade(wall,j,-11.6,0,2,rand()<.5?3.28:1.85,houses[(i+j+13)%6],rand()<.46);
    }
    for(let i=0;i<grid.length;i++){
      let x=i%25,z=Math.floor(i/25),s=grid[i];
      if(s==='W'){
        box(p,0xd77a59,x,.89,z,1,1.78,1);
        box(p,0x9a3745,x,1.8,z,1.05,.12,1.05);
        box(p,trim,x,1.69,z,1.01,.09,1.01);
        for(let [d,a] of [[1,Math.PI/2],[-1,-Math.PI/2],[25,0],[-25,Math.PI]]){
          if(grid[i+d]!=='.')continue;
          const g=group(p,x,0,z);g.rotation.y=a;
          box(g,wood,0,.08,.515,1,.16,.04);
          box(g,0x16475b,0,.942,.525,.685,.784,.06);
          box(g,day?0x98deec:lamp,0,.94,.56,.54,.63,.047);
          box(g,0x155268,0,.95,.594,.053,.695,.042);
          box(g,0x155268,0,.945,.594,.59,.045,.042);
          box(g,trim,0,.53,.547,.738,.082,.138);
        }
        if(grid[i+1]==='W'&&grid[i+25]==='W'&&grid[i+26]==='.'){
          box(p,0x874259,x+2,1.87,z+2,4.99,.12,4.99);
        }
      }
      if(s==='B'&&grid[i-1]!=='B')stall(p,x,z);
      if(s==='C')crate(p,x,z);
      if(s==='R'&&grid[i-25]!=='R')rickshaw(p,x,z);
      if(s==='W'&&grid[i+25]==='.'&&grid[i+1]==='W'&&grid[i-1]!=='W')bicycle(p,x+.45,z+.596);
      if(s==='T')tree(p,x,z);
      if(s==='H'){
        box(p,0x147665,x,.42,z,.97,.84,.97);
        for(let a=0;a<5;a++)obj(p,leaf,a%2?0x39a35b:0x72bc48,x+(rand()-.5)*.65,.82,z+(rand()-.5)*.65,.63,.6,.6);
        for(let a=0;a<5;a++)obj(p,leaf,0xff4f82,x+(rand()-.5)*.84,1.055,z+(rand()-.5)*.85,.14,.17,.15);
      }
    }
    let fair=grid.includes('B');
    for(let z of (fair?[2,6,10,14,18,22]:[2,9,15,22])){
      for(let j=0;j<24;j++){
        let h=x=>2.56+.006*(x-12)**2;
        pipe(p,dark,[j,h(j),z],[j+1,h(j+1),z],.023);
        if(fair&&j%2===0){
          let yy=h(j)-.213;
          const tone=j%4===0?0xe93a4a:0xe48524;
          obj(p,rod,tone,j,yy+.161,z,.205,.095,.205);
          obj(p,rod,tone,j,yy-.161,z,.205,.054,.205);
          ball(p,lamp,j,yy,z,.314,.335,.314);
          obj(p,rod,tone,j,yy-.26,z,.029,.16,.029);
          for(let u of [-1,1])box(p,tone,j+u*.095,yy,z,.019,.263,.24);
        }else obj(p,leaf,lamp,j,h(j)-.08,z,.142,.169,.142);
        obj(p,cone,houses[j%6],j+.5,h(j+.5)-.154,z,.27,.34,.046).rotation.z=Math.PI;
      }
    }
    modelRoot=bake(p);
    const ground=tex(1536,(c,n)=>{
      const step=n/24;c.fillStyle=day?'#886c68':'#393a5c';c.fillRect(0,0,n,n);
      for(let j=0;j<96;j++){
        for(let i=-1;i<48;i++){
          let x=(i+.5*(j%2))*32,y=j*16,val=Math.floor(rand()*19);
          c.fillStyle=day?'rgb('+(188+val)+','+(151+val)+','+(119+val)+')':'rgb('+(80+val)+','+(82+val)+','+(114+val)+')';
          c.fillRect(x,y,31,15);c.fillStyle='#ffffff1e';c.fillRect(x,y,30,1.3);
        }
      }
      for(let j=0;j<5000;j++){c.fillStyle=rand()<.5?'#ffffff19':'#110d292c';c.fillRect(rand()*n,rand()*n,3,1)}
      for(let j=0;j<grid.length;j++)if(grid[j]!=='.'){
        let x=j%25*step,y=Math.floor(j/25)*step;
        const g=c.createRadialGradient(x,y,16,x,y,64);g.addColorStop(0,'#10112ec7');g.addColorStop(1,'#12132800');
        c.fillStyle=g;c.fillRect(x-64,y-64,128,128);
        if(grid[j]==='W'||grid[j]==='#'){
          let f=c.createRadialGradient(x,y,24,x,y,85);f.addColorStop(0,day?'#ffc45211':'#ffad4e55');f.addColorStop(1,'#ffad4e00');c.fillStyle=f;c.fillRect(x-85,y-85,170,170);
        }
      }
      if(fair){
        for(let y=2;y<=22;y+=4)for(let x=2;x<=22;x+=2){
          let dx=x*step,dy=y*step;
          let halo=c.createRadialGradient(dx,dy,4,dx,dy,110);
          halo.addColorStop(0,'#ffd78b53');halo.addColorStop(1,'#ffab4f00');
          c.fillStyle=halo;c.fillRect(dx-111,dy-111,222,222);
        }
        // White alpana motifs decorate the festival route.
        for(let y of [8,12,16,20]){
          c.save();c.translate(12*step,y*step);c.strokeStyle='#ffebc899';c.lineWidth=2;
          for(let a=0;a<12;a++){
            c.rotate(Math.PI/6);c.beginPath();c.ellipse(0,26,5,16,0,0,7);c.stroke();
            c.fillStyle='#ffc35fbd';c.beginPath();c.arc(0,48,2.7,0,7);c.fill();
          }
          c.beginPath();c.arc(0,0,10,0,7);c.stroke();c.restore();
        }
      }
      for(let i=0;i<600;i++){c.fillStyle=i%3?'#eb7995':'#ffc450';c.fillRect(rand()*n,rand()*n,4,2)}
    });
    const floor=new T.Mesh(new T.PlaneGeometry(24,24),new T.MeshBasicMaterial({map:ground}));floor.rotation.x=-Math.PI/2;floor.position.set(12,0,12);modelRoot.add(floor);
  }
  const coats=[0xff731e,0x02b7c1,0xe94580,0x65b33c,0x785bff],skin=0xc97a4e,hair=0x302031;
  function kid(id){
    const girl=id===0, root=group(scene),body=group(root),head=group(body,0,.81,0),limbs=[];
    const shirt=new T.MeshLambertMaterial({color:coats[id]});
    ball(body,shirt,0,.492,0,.386,.467,.323);
    box(body,dark,0,.31,0,.281,.12,.228);
    ball(head,skin,0,.015,-.056,.412,.387,.409);
    ball(head,hair,0,.084,.011,.445,.395,.41);
    for(let s of [-1,1]){
      ball(head,skin,.206*s,.015,-.058,.079,.108,.07);
      ball(head,0xffffed,s*.084,.015,-.235,.075,.098,.038);
      ball(head,dark,s*.084,.01,-.253,.046,.064,.024);
      ball(head,0xffffff,s*.084+.009,.027,-.266,.018,.019,.013);
      ball(head,hair,s*.089,.086,-.232,.085,.018,.025).rotation.z=-s*.12;
      let leg=group(body,s*.095,.316,0),arm=group(body,s*.189,.608,0);
      obj(leg,rod,0x28254c,0,-.121,0,.123,.245,.13);
      ball(leg,0xfff3db,0,-.252,-.03,.158,.134,.246);
      box(leg,shirt,0,-.256,.043,.145,.052,.086);
      ball(arm,shirt,0,-.115,0,.13,.282,.14);
      ball(arm,skin,0,-.25,0,.11,.125,.122);
      arm.rotation.z=s*.17;
      if(girl&&s===1){
        obj(arm,rod,dark,0,-.26,-.036,.086,.217,.086).rotation.x=Math.PI/2;
        obj(arm,rod,lamp,0,-.26,-.144,.119,.032,.119).rotation.x=Math.PI/2;
      }
      limbs.push([s,arm,leg]);
    }
    ball(head,0x7a3033,0,-.069,-.238,.079,.024,.021);
    ball(head,hair,.027,.152,-.185,.345,.134,.12);
    if(girl){
      ball(head,shirt,0,.161,.005,.49,.271,.505);
      ball(head,shirt,0,.106,.213,.404,.057,.303);
      ball(head,hair,0,.117,.267,.188,.194,.204);
      ball(head,hair,0,.026,.339,.222,.291,.218);
      ball(head,hair,0,-.083,.344,.192,.174,.214);
      obj(head,rod,0xffde5d,0,.11,.233,.155,.054,.155).rotation.x=Math.PI/2;
    } else{
      ball(head,shirt,0,.051,.047,.534,.522,.484);
      for(let s of [-1,1]){
        obj(head,cone,shirt,s*.171,.275,.017,.211,.21,.143).rotation.z=-s*.53;
        obj(head,cone,0xffbda0,s*.174,.28,-.014,.151,.163,.116).rotation.z=-s*.53;
        box(body,0xffcd59,s*.128,.529,-.084,.045,.264,.076);
      }
      ball(body,0xe58322,0,.485,.187,.304,.359,.155);
      box(body,0xffbd32,0,.488,.213,.271,.273,.132);
      box(body,0xf59b26,0,.44,.278,.236,.114,.034);
      box(body,0xffe572,0,.517,.29,.225,.025,.028);
      ball(body,0xfff7bc,0,.437,.299,.058,.048,.016);
      for(let j=-1;j<2;j++)ball(body,0xfff7bc,.029*j,.47-.008*Math.abs(j),.298,.016,.019,.012);
    }
    const shade=decal(scene,shadow,0,0,.77,.58,.86);
    return {root,limbs,body,head,shirt,shade};
  }
  const actors=coats.map((_,i)=>kid(i));
  const light=new T.SpotLight(0xffdb8b,8,6,.344,.48,1.4);
  scene.add(light,light.target);
  const lightTip=group(scene);
  const glow=tex(128,c=>{
    const g=c.createRadialGradient(64,64,6,64,64,64);
    g.addColorStop(0,'#ffdf8ee0');g.addColorStop(.65,'#ffbb4f8a');g.addColorStop(1,'#ffba4b00');
    c.fillStyle=g;c.fillRect(0,0,128,128);
  });
  const pool=decal(scene,glow,0,0,1,1,.86);
  pool.material.blending=T.AdditiveBlending;
  const beam=obj(lightTip,new T.CylinderGeometry(.04,.93,3.1,26,1,true),new T.MeshBasicMaterial({color:0xffd583,transparent:true,depthWrite:false,opacity:.13,side:T.DoubleSide,blending:T.AdditiveBlending}),0,0,-1.55,1,1,1);
  beam.rotation.x=Math.PI/2;
  let w=0,h=0;
  function render(o){
    const width=canvas.clientWidth||innerWidth,height=canvas.clientHeight||innerHeight;
    if(o.map){eco=Boolean(o.eco);w=0;smoothBack=2.23;}
    if(w!==width||h!==height){
      w=width;h=height;cam.aspect=w/h;cam.updateProjectionMatrix();
      r.setPixelRatio(Math.min(window.devicePixelRatio||1,eco?1:1.6,(eco?920:1500)/w));r.setSize(w,h,false);
    }
    if(o.map){
      const key=o.map+o.day;
      if(key!==lastKey){build(o);lastKey=key}
    }
    if(!grid)throw Error('Waiting for map');
    sound(o.fx||[],o.music,o.time);
    let own=o.kids[o.p], a=o.yaw;
    for(let i=0;i<5;i++){
      let k=o.kids[i],ch=actors[i],sway=k[7]?Math.sin(k[3]):0;
      ch.root.visible=ch.shade.visible=!k[6];
      ch.root.position.set(k[0],k[4],k[1]);ch.root.rotation.y=-k[2];
      ch.body.position.y=.023*Math.abs(sway);
      ch.body.rotation.x=k[5]?-.23:-.057;
      ch.body.scale.y=k[5]?.725:1;
      ch.shade.position.set(k[0],.009,k[1]);ch.head.rotation.z=.04*sway;
      ch.shirt.color.set(i===o.p&&o.color?o.color:coats[i]);
      for(let [s,arm,leg] of ch.limbs){
        leg.rotation.x=k[4]>0?s*.57:s*sway*.69+(k[5]?.4:0);
        arm.rotation.x=(i===0&&s===1)?.12:s*sway*-.73+(k[4]>0?1.03:0);
      }
    }
    const s=o.kids[0],dx=Math.sin(s[2]),dz=-Math.cos(s[2]);
    lightTip.visible=light.visible=o.lamp;
    light.position.set(s[0]-dz*.22+dx*.15,.5+s[4],s[1]+dx*.22+dz*.15);
    light.target.position.set(light.position.x+dx*3,.02,light.position.z+dz*3);
    lightTip.position.copy(light.position);lightTip.lookAt(light.target.position);lightTip.rotateY(Math.PI);
    const block=(x,z)=>grid[Math.round(z)*25+Math.round(x)]!=='.';
    let reach=.04;for(;reach<3.1;reach+=.07)if(block(light.position.x+dx*reach,light.position.z+dz*reach))break;
    beam.scale.y=reach/3.1;beam.scale.x=beam.scale.z=reach/3.1;beam.position.z=-reach/2;light.distance=reach+.45;
    pool.visible=o.lamp;
    pool.scale.set(reach*.55,reach,1);
    pool.position.set(light.position.x+dx*reach*.56,.012,light.position.z+dz*reach*.56);
    pool.rotation.z=-s[2];
    trails.forEach((m,i)=>{
      m.visible=i<o.marks.length;if(!m.visible)return;
      let j=o.marks[i],l=o.marks[i+1]??o.marks[i-1]??j;
      m.position.set(j%25,.023,Math.floor(j/25));
      m.material.opacity=.84+.14*Math.cos(o.time*5-i);
      m.rotation.z=Math.atan2(j%25-l%25,Math.floor(j/25)-Math.floor(l/25))+(i===o.marks.length-1?Math.PI:0);
      m.rotateZ(i%2?.12:-.12);
    });
    gifts.forEach(({g,tail,ring},i)=>{
      const tile=o.kites[i];
      g.visible=ring.visible=tile!==undefined;if(tile===undefined)return;
      const x=tile%25,z=Math.floor(tile/25);
      g.position.set(x,.805+.096*Math.sin(o.time*2.5+i),z);
      g.rotation.y=-a+.54*Math.sin(o.time*2+i);g.rotation.z=.14*Math.cos(o.time*3+i);
      ring.position.set(x,.019,z);tail.rotation.z=.58*Math.sin(o.time*6+i);
      ring.scale.setScalar(1+.16*Math.sin(o.time*3+i));
    });
    const fx=Math.sin(a),fz=-Math.cos(a);
    let back=.02,dist=o.peek?2.85:2.23;
    for(let d=.05;d<dist;d+=.04){
      let x=own[0]-d*fx,z=own[1]-d*fz;
      if(block(x-.12,z-.12)||block(x-.12,z+.12)||block(x+.12,z-.12)||block(x+.12,z+.12))break;
      back=d;
    }
    const dt=Math.max(0,Math.min(.2,o.time-previous));previous=o.time;
    // Pull in immediately at a wall, then ease out when the way clears.
    smoothBack=Math.min(back,smoothBack+(back-smoothBack)*(1-Math.exp(-9*dt)));
    const pov=o.first&&!o.peek;
    back=pov?0:smoothBack;
    const close=back<.84;
    actors[o.p].root.visible=!close;
    let cy=close?(own[5]?.703:.974):1.04+.205*back;
    const goalFov=o.dash?76:pov?71:60;
    if(Math.abs(cam.fov-goalFov)>.1){cam.fov+=(goalFov-cam.fov)*(1-Math.exp(-10*dt));cam.updateProjectionMatrix()}
    if(o.peek)cy=2.61;
    let cx=own[0]-fx*back,cz=own[1]-fz*back;
    const indoors=(x,z)=>grid.slice(Math.round(z)*25,Math.round(z)*25+Math.round(x)).includes('W') &&
      [1,2,3].some(j=>grid[Math.round(z)*25+Math.round(x)-j]==='W')&&[1,2,3].some(j=>grid[Math.round(z)*25+Math.round(x)+j]==='W');
    cy=Math.min(indoors(cx,cz)||indoors(own[0],own[1])?1.57:3.5,cy+own[4]*.52);
    cam.position.set(cx,cy,cz);
    cam.lookAt(own[0]+fx*1.9, (close?(own[5]?.59:.81):.584)+own[4]*.4+(1.9+back)*o.pitch,own[1]+fz*1.9);
    globe.position.copy(cam.position);
    r.render(scene,cam);
  }
  send=render;
  canvas.addEventListener('webglcontextrestored',()=>location.reload());
  release=()=>{
    send=null;release=null;
    r.dispose();
    if(!canvas.isConnected)r.forceContextLoss();
  };
  return true;
};
})();
