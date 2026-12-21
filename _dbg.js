const C=window.__cafe;const scene=C.pets[0].root.parent;const skm=p=>p.root.children.find(o=>o.isSkinnedMesh);
const COLS=[0x888888,0xffff00,0xff2222,0xff88ff,0xaa00ff,0x2255ff,0x00ccff,0x22aa22,0x88ff88,0xff8800,0xffcc66,0x884400,0xcc8855,0x00ffaa,0x007755];
window.dbgW=(p,on=true)=>{const m=skm(p);if(!on){if(m.userData.om){m.material=m.userData.om;m.geometry=m.userData.og;}return;}
 if(!m.userData.om){m.userData.om=m.material;m.userData.og=m.geometry;}
 const g0=m.userData.og,g=new g0.constructor();g.setIndex(g0.index);for(const [n,a] of Object.entries(g0.attributes))if(n!=='color')g.setAttribute(n,a);
 const si=g0.attributes.skinIndex,sw=g0.attributes.skinWeight,n=si.count,col=new Float32Array(n*3);
 for(let i=0;i<n;i++){let r=0,gg=0,b=0;for(let j=0;j<4;j++){const w=sw.getComponent(i,j),c=COLS[si.getComponent(i,j)];r+=w*((c>>16)&255)/255;gg+=w*((c>>8)&255)/255;b+=w*(c&255)/255;}col[i*3]=r;col[i*3+1]=gg;col[i*3+2]=b;}
 g.setAttribute('color',new g0.attributes.position.constructor(col,3));g.boundingSphere=g0.boundingSphere;m.geometry=g;m.material=new m.material.constructor({vertexColors:true,roughness:1,metalness:0});};
window.joints=(p,on=true)=>{const m=skm(p);let px=null;p.root.traverse(o=>{if(o.isMesh&&!o.visible&&!px)px=o;});
 m.skeleton.bones.forEach(b=>{b.children.filter(o=>o.userData.dbgJ).forEach(o=>o.removeFromParent());if(!on)return;const s=new px.constructor(px.geometry,new m.material.constructor({color:0,depthTest:false}));s.scale.setScalar(.022);s.renderOrder=999;s.userData.dbgJ=1;b.add(s);});};
window.freeze=(list,{cols=6,gap=1.7,state='idle',heading=Math.PI/2,cam=[0,1.4,7.5],tgt=[0,.5,-1],fn=null}={})=>{C.pets.forEach(p=>{p.root.visible=false;if(p._upd){p.update=p._upd;delete p._upd;}});
 list.forEach((p,i)=>{p.root.visible=true;const r=Math.floor(i/cols),c=i%cols;p.pos.set((c-(cols-1)/2)*gap,0,r*-2.2+1);p.surface=null;p.lookTarget=null;p.hovered=false;
  p._upd=p.update;p.update=(dt,t)=>{p.state=state;p.speedNow=0;p.lookTarget=null;p.heading=heading;if(fn)fn(p,dt,t);p.animate(dt,t);};});
 C.controls.target.set(...tgt);C.camera.position.set(...cam);C.controls.update();};
window.unfreeze=()=>{C.pets.forEach(p=>{p.root.visible=true;if(p._upd){p.update=p._upd;delete p._upd;}});};
window.isolate=(on)=>{scene.children.forEach(o=>{if(C.pets.some(p=>p.root===o)||o.isLight)return;if(on){if(o.userData._v===undefined)o.userData._v=o.visible;o.visible=false;}else if(o.userData._v!==undefined){o.visible=o.userData._v;delete o.userData._v;}});};
window.mkPets=async(keys)=>{const out=[];for(const [sp,vi] of keys){const v=C.VARIANTS[sp][vi];if(v.glb)await C.loadGLB([v.glb]);const p=new C.Pet({name:v.breed,species:sp,variant:v,trait:'lazy',pos:null});out.push(p);}return out;};
'dbg ok'
