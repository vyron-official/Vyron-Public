(function(){
var el=document.getElementById("vy-state"),S=el?JSON.parse(el.textContent):{};
var root=document.body,deps=[];
function get(o,p){var v=o;for(var k of String(p).split(".")){if(v==null)return undefined;v=v[k]}return v}
function put(o,p,val){var ks=String(p).split("."),v=o;for(var i=0;i<ks.length-1;i++){if(v[ks[i]]==null)v[ks[i]]={};v=v[ks[i]]}v[ks[ks.length-1]]=val}
function lit(t){t=t.trim();try{return JSON.parse(t)}catch(e){return t.replace(/^['"]|['"]$/g,"")}}
function test(expr,scope){var m=/^(!?)([\w.@]+)(?:\s*(==|!=|>=|<=|>|<)\s*(.+))?$/.exec(expr.trim());if(!m)return false;var v=look(m[2],scope);
if(m[3]){var r=lit(m[4]);switch(m[3]){case"==":return v==r;case"!=":return v!=r;case">":return v>r;case"<":return v<r;case">=":return v>=r;case"<=":return v<=r}}
var t=Array.isArray(v)?v.length>0:!!v;return m[1]?!t:t}
function look(k,scope){if(scope&&k.split(".")[0]==="item")return get(scope,k);if(k==="@index"&&scope)return scope["@index"];return get(S,k)}
function fmt(v){return v==null?"":typeof v==="object"?JSON.stringify(v):String(v)}
function tpl(t,scope){return t.replace(/\{([\w.@]+)\}/g,function(_,k){return fmt(look(k,scope))})}
function paint(node,scope){
 node.querySelectorAll("[data-bind]").forEach(function(n){if(inEach(n,node))return;var v=fmt(look(n.dataset.bind,scope));if(n.textContent!==v)n.textContent=v});
 node.querySelectorAll("[data-tpl]").forEach(function(n){if(inEach(n,node))return;var v=tpl(n.dataset.tpl,scope);if(n.textContent!==v)n.textContent=v});
 node.querySelectorAll("[data-show]").forEach(function(n){if(inEach(n,node))return;n.classList.toggle("vy-hidden",!test(n.dataset.show,scope))});
 node.querySelectorAll("[data-class]").forEach(function(n){if(inEach(n,node))return;var c=JSON.parse(n.dataset.class);for(var k in c)n.classList.toggle(c[k],test(k,scope))});
 node.querySelectorAll("[data-disabled]").forEach(function(n){if(inEach(n,node))return;n.disabled=test(n.dataset.disabled,scope)});
 node.querySelectorAll("[data-model]").forEach(function(n){if(inEach(n,node))return;var v=get(S,n.dataset.model);
  if(n.type==="checkbox")n.checked=!!v;else if(n.type==="radio")n.checked=fmt(v)===n.value;else if(document.activeElement!==n&&n.value!==fmt(v))n.value=fmt(v)});
 node.querySelectorAll("[data-width]").forEach(function(n){if(inEach(n,node))return;var w=Number(look(n.dataset.width,scope))||0;n.style.width=Math.max(0,Math.min(100,w))+"%"});
 node.querySelectorAll("[data-each]").forEach(function(n){if(inEach(n,node))return;each(n)})}
function inEach(n,top){var p=n.parentElement;while(p&&p!==top){if(p.hasAttribute("data-each")||p.tagName==="TEMPLATE")return true;p=p.parentElement}return false}
function each(host){var list=get(S,host.dataset.each)||[],tpl=host.querySelector(":scope > template");
 var sig=JSON.stringify(list);if(host._sig===sig)return;host._sig=sig;
 Array.from(host.children).forEach(function(c){if(c!==tpl)c.remove()});
 if(!list.length&&host.dataset.empty){var e=document.createElement("div");e.className="vy-muted";e.textContent=host.dataset.empty;host.appendChild(e)}
 list.forEach(function(item,i){var f=tpl.content.cloneNode(true),w=document.createElement("div");w.className="vy-item";w.dataset.index=i;w.appendChild(f);
  var scope={item:item,"@index":i};w._scope=scope;host.appendChild(w);paintItem(w,scope)})}
function paintItem(w,scope){
 w.querySelectorAll("[data-bind]").forEach(function(n){n.textContent=fmt(look(n.dataset.bind,scope))});
 w.querySelectorAll("[data-tpl]").forEach(function(n){n.textContent=tpl(n.dataset.tpl,scope)});
 w.querySelectorAll("[data-show]").forEach(function(n){n.classList.toggle("vy-hidden",!test(n.dataset.show,scope))});
 w.querySelectorAll("[data-class]").forEach(function(n){var c=JSON.parse(n.dataset.class);for(var k in c)n.classList.toggle(c[k],test(k,scope))})}
function theme(m){var r=document.documentElement,cur=r.dataset.theme||(matchMedia("(prefers-color-scheme:dark)").matches?"dark":"light");var n=m==="toggle"?(cur==="dark"?"light":"dark"):m;if(n==="auto")r.removeAttribute("data-theme");else r.dataset.theme=n;try{n==="auto"?localStorage.removeItem("vy-theme"):localStorage.setItem("vy-theme",n)}catch(e){}}
function toast(msg,kind,ms){var h=document.getElementById("vy-toasts");if(!h){h=document.createElement("div");h.id="vy-toasts";h.className="vy-toasts";h.setAttribute("aria-live","polite");document.body.appendChild(h)}
 var t=document.createElement("div");t.className="vy-toast "+(kind||"");t.textContent=msg;h.appendChild(t);setTimeout(function(){t.classList.add("out");setTimeout(function(){t.remove()},300)},ms||3200)}
function render(){paint(root,null)}
function run(a,ctx){
 if(Array.isArray(a)){return a.reduce(function(p,x){return p.then(function(){return run(x,ctx)})},Promise.resolve())}
 var v;switch(a.op){
 case"set":put(S,a.key,a.value);break;
 case"inc":put(S,a.key,(Number(get(S,a.key))||0)+(a.by==null?1:a.by));break;
 case"toggle":put(S,a.key,!get(S,a.key));break;
 case"copy":put(S,a.key,get(S,a.from));break;
 case"push":v=a.from?get(S,a.from):a.value;if(a.skip_empty&&(v==null||String(v).trim()==="")){if(a.clear&&a.from)put(S,a.from,"");break}
  var arr=get(S,a.key)||[];put(S,a.key,arr.concat([a.as?(function(){var o={};o[a.as]=v;if(a.extra)for(var k in a.extra)o[k]=a.extra[k];return o})():v]));if(a.clear)put(S,a.from,a.clear_to==null?"":a.clear_to);break;
 case"remove":if(ctx&&ctx.index!=null){var l=(get(S,a.key)||[]).slice();l.splice(ctx.index,1);put(S,a.key,l)}break;
 case"toggle_item":if(ctx&&ctx.index!=null){var l2=(get(S,a.key)||[]).map(function(x,i){if(i===ctx.index){var c=Object.assign({},x);c[a.field]=!c[a.field];return c}return x});put(S,a.key,l2)}break;
 case"post":case"get":{var send={};(a.send||[]).forEach(function(k){send[k]=get(S,k)});put(S,"_busy",true);put(S,"_error","");render();
  var opt={method:a.op==="post"?"POST":"GET",headers:{"Content-Type":"application/json","Accept":"application/json"}};if(a.op==="post")opt.body=JSON.stringify(send);
  return fetch(a.url,opt).then(function(r){return r.json().catch(function(){return{}}).then(function(d){if(!r.ok){put(S,"_error",d.error||("HTTP "+r.status));if(d.errors)put(S,"_errors",d.errors);return}
   put(S,"_errors",{});if(a.into)put(S,a.into,d);else for(var k in d)S[k]=d[k];if(a.then)return run(a.then,ctx)})}).catch(function(e){put(S,"_error",String(e))}).then(function(){put(S,"_busy",false);render()})}
 case"theme":theme(a.value||"toggle");break;
 case"toast":toast(a.message,a.kind,a.ms);break;
 case"clipboard":try{navigator.clipboard.writeText(String(a.from?get(S,a.from):a.value))}catch(e){}break;
 case"scroll":var t=document.querySelector(a.to);if(t)t.scrollIntoView({behavior:"smooth"});break;
 case"navigate":location.href=a.url;break}
 return Promise.resolve()}
function handler(sel,attr,evt,pick){root.addEventListener(evt,function(e){var n=e.target.closest(sel);if(!n)return;if(pick)pick(n,e)})}
root.addEventListener("click",function(e){var n=e.target.closest("[data-on-click]");if(!n)return;if(n.tagName==="A"&&!n.dataset.onClick)return;e.preventDefault();
 var it=n.closest(".vy-item"),ctx=it?{index:Number(it.dataset.index)}:null;run(JSON.parse(n.dataset.onClick),ctx).then(render)});
root.addEventListener("input",function(e){var n=e.target.closest("[data-model]");if(!n)return;put(S,n.dataset.model,n.type==="checkbox"?n.checked:((n.type==="number"||n.type==="range")&&n.value!==""?Number(n.value):n.value));render()});
root.addEventListener("change",function(e){var n=e.target.closest("[data-model]");if(!n||n.tagName!=="SELECT"&&n.type!=="checkbox"&&n.type!=="radio")return;put(S,n.dataset.model,n.type==="checkbox"?n.checked:n.value);render()});
root.addEventListener("click",function(e){var d=e.target.closest("[data-dismiss]");if(d&&e.target===d){put(S,d.dataset.dismiss,false);render()}});
document.addEventListener("keydown",function(e){if(e.key!=="Escape")return;var o=document.querySelector(".vy-overlay[data-dismiss]:not(.vy-hidden)");if(o){put(S,o.dataset.dismiss,false);render()}});
if("IntersectionObserver"in window){var io=new IntersectionObserver(function(es){es.forEach(function(x){if(x.isIntersecting){x.target.classList.add("in");io.unobserve(x.target)}})},{threshold:.12});document.querySelectorAll(".vy-reveal").forEach(function(n){io.observe(n)})}else document.querySelectorAll(".vy-reveal").forEach(function(n){n.classList.add("in")});
root.addEventListener("submit",function(e){var f=e.target.closest("form[data-on-submit]");if(!f)return;e.preventDefault();run(JSON.parse(f.dataset.onSubmit),null).then(render)});
window.vy={state:S,render:render,run:run,theme:theme,toast:toast};
render();
})();
