// Orthographic preview of the actual triangles. Works offline, even without WebGL.
function defaultView(i) {
  const top = [1,2,16,18,20,24,41,42,47,48,70,71,77,92,101,102,105,109,117,118,121,122,125,130].includes(i+1);
  return [top ? -.34 : .48, top ? .91 : .40];
}
function drawModel(buffer, size, yaw, pitch, zoom=1) {
  const surface=buffer.grime?grimePixels:atlasPixels;
  const count = buffer.world ? buffer.positions.length/9 : buffer.byteLength/34;
  const positions = buffer.positions || new Int16Array(buffer,0,count*9);
  const uv = buffer.uv || new Uint16Array(buffer,count*18,count*6);
  const paint = buffer.paint || new Uint8Array(buffer,count*30);
  const proj = new Float32Array(count*9);
  const sx=Math.sin(yaw), cx=Math.cos(yaw), sy=Math.sin(pitch), cy=Math.cos(pitch);
  let left=Infinity,right=-Infinity,bottom=Infinity,top=-Infinity;
  for(let k=0;k<positions.length;k+=3){
    const a=positions[k],b=positions[k+1],c=positions[k+2],z=a*sx+c*cx;
    const x=a*cx-c*sx, y=b*cy-z*sy;
    left=Math.min(left,x); right=Math.max(right,x);
    bottom=Math.min(bottom,y); top=Math.max(top,y);
    proj[k]=x; proj[k+1]=y; proj[k+2]=b*sy+z*cy;
  }
  const scale=buffer.world ? size/buffer.world : .84*size*zoom/Math.max(right-left,top-bottom);
  const u=buffer.world ? size*.5 : size*.5-(left+right)*scale*.5;
  const v=buffer.world ? size*.54 : size*.5+(top+bottom)*scale*.5;
  const pixels=new Uint8ClampedArray(size*size*4);
  const depth = new Float32Array(size*size).fill(-Infinity);
  for(let t=0;t<count;t++){
    const k=t*9;
    const x=u+proj[k]*scale,y=v-proj[k+1]*scale,z=proj[k+2]*scale;
    const ax=scale*(proj[k+3]-proj[k]),ay=scale*(proj[k+1]-proj[k+4]),az=scale*(proj[k+5]-proj[k+2]);
    const bx=scale*(proj[k+6]-proj[k]),by=scale*(proj[k+1]-proj[k+7]),bz=scale*(proj[k+8]-proj[k+2]);
    const det=ax*by-ay*bx;
    if(det>=-1e-8) continue;
    const nx=az*by-ay*bz, ny=az*bx-ax*bz, nz=-det;
    const inv=1/Math.hypot(nx,ny,nz);
    const diffuse=Math.max(0,(-nx*.49+ny*.76+nz*.427)*inv);
    const rim=Math.max(0,(nx*.72+ny*.64-nz*.24)*inv);
    const metal=paint[t*4+3]===128, glow=paint[t*4+3]===255;
    const spec=Math.pow(Math.max(0,(-nx*.29+ny*.45+nz*.843)*inv),metal?16:28);
    const light=glow?1.23:.685+.52*diffuse+.095*ny*inv;
    const reflected=spec*(metal?102:22);
    const r=paint[t*4]*light+reflected+rim*22;
    const g=paint[t*4+1]*light+reflected+rim*54;
    const b=paint[t*4+2]*light+reflected+rim*62+12*(1-diffuse);
    const x0=Math.max(0,Math.ceil(x+Math.min(0,ax,bx))),x1=Math.min(size-1,x+Math.max(0,ax,bx));
    const y0=Math.max(0,Math.ceil(y+Math.min(0,ay,by))),y1=Math.min(size-1,y+Math.max(0,ay,by));
    for(let j=y0;j<=y1;j++) for(let i=x0;i<=x1;i++){
      const f=((i-x)*by-(j-y)*bx)/det,h=(ax*(j-y)-ay*(i-x))/det;
      if(f<0||h<0||f+h>1) continue;
      const at=i+size*j,d=z+f*az+h*bz;
      if(depth[at]>=d) continue;
      depth[at]=d;
      const m=6*t;
      const s=Math.round(uv[m]*(1-f-h)+uv[m+2]*f+uv[m+4]*h);
      const q=Math.round(uv[m+1]*(1-f-h)+uv[m+3]*f+uv[m+5]*h);
      const tex=t<buffer.heroFaces?1:surface[q*1024+s]/255;
      pixels[4*at]=r*tex; pixels[4*at+1]=g*tex; pixels[4*at+2]=b*tex; pixels[4*at+3]=255;
    }
  }
  // Short-range occlusion cues at contacts between neighbouring surfaces.
  const offsets=[];
  for(let i=0;i<16;i++){
    const radius=(.005+.0017*i)*size;
    offsets.push(Math.round(radius*Math.sin(i*2.4))*size+Math.round(radius*Math.cos(i*2.4)));
  }
  for(let j=0;j<depth.length;j++){
    if(depth[j]===-Infinity) continue;
    let occ=0;
    for(const offset of offsets) {
      const gap=(depth[j+offset]-depth[j])/size;
      if(gap>.009 && gap<.185) occ+=1-gap*4;
    }
    const gain=1-.039*occ;
    pixels[4*j]*=gain; pixels[4*j+1]*=gain; pixels[4*j+2]*=gain;
  }
  return pixels;
}

// An orthographic diorama. Units here are metres. Keep the same assets in place
// as the field of view expands from the width of a mortar seam to a sewer chamber.
async function sewerScene(side, records, geometry, mote){
  const world=side*4.8;
  const placement=[
    [109,0,0,0],[110,-.004,0,-.018],[101,-.012,0,.008],[102,.014,0,.013],
    [103,.022,0,-.009],[104,-.017,0,-.003],[105,0,0,.018],
    [106,.009,0,.003],[107,-.008,0,-.005],[108,.015,0,-.006],
    [118,0,-.006,0],[135,.049,-.003,-.043],[136,-.049,-.003,-.027],[137,.084,-.003,-.097],
    [139,-.159,-.003,-.128],[142,.36,-.003,-.326],[144,-.472,-.003,-.376],
    [117,0,-.014,-2],[118,-2,-.006,0],[118,2,-.006,0],[118,2,-.006,-2],[118,-2,-.006,-2],
    [113,-1.59,0,-1.664],[128,1.521,0,-1.214],[112,0,0,-2.744]
  ];
  const parts=[], trace=[];
  const hero=await mote;
  parts.push([hero,side,0,0,0]);
  for(const [id,x,y,z] of placement){
    const m=records[id-1],span=Math.max(m.width,m.depth,m.height);
    if(Math.hypot(x,z)>world*.85+span*.73) continue;
    const t=Math.min(1,Math.max(0,(span/side-.075)/.375));
    const cover=span/world*(1+.75*t*t*(3-2*t));
    const tier=cover>=(span<.08 ? .09 : .18)?0:cover>=(span<.08 ? .0225 : .045)?1:2;
    const culled=m.role==='detail'&&cover<.006;
    if([106,109,110].includes(id)) trace.push([m.name,culled?'Culled':'LOD '+tier]);
    if(culled)continue;
    const raw=await geometry(id-1,tier);
    const bounds=m.bounds[tier];
    parts.push([raw,bounds[0],x+bounds[1],y+bounds[2]-side*.5-(m.kg?m.bottom:0),z+bounds[3]]);
  }
  const n=parts.reduce((s,[raw])=>s+raw.byteLength/34,0);
  const positions=new Float32Array(n*9),uv=new Uint16Array(n*6),paint=new Uint8Array(n*4);
  let ptr=0;
  for(const [raw,span,x,y,z] of parts){
    const count=raw.byteLength/34,coords=new Int16Array(raw,0,count*9);
    for(let k=0;k<coords.length;k+=3){
      positions[ptr*9+k]=x+coords[k]*span/64000;
      positions[ptr*9+k+1]=y+coords[k+1]*span/64000;
      positions[ptr*9+k+2]=z+coords[k+2]*span/64000;
    }
    uv.set(new Uint16Array(raw,count*18,count*6),ptr*6);
    paint.set(new Uint8Array(raw,count*30),ptr*4);
    ptr+=count;
  }
  return {world,positions,paint,uv,trace,grime:true,heroFaces:hero.byteLength/34};
}
