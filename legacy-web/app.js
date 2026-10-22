import { goalProgress, validState } from './fitness.js';
const key='momentum-fitness-v1';
let state={workouts:[],weights:[],goals:[]};
const $=s=>document.querySelector(s);
const escape=s=>String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
function notify(message){$('#status').textContent=message;clearTimeout(notify.timer);notify.timer=setTimeout(()=>$('#status').textContent='',5000);}
try{const raw=localStorage.getItem(key);if(raw){const parsed=JSON.parse(raw);if(!validState(parsed))throw Error();state=parsed;}}catch{notify('Saved data could not be loaded. Existing browser data has not been overwritten.');}
const date=new Date();const today=`${date.getFullYear()}-${String(date.getMonth()+1).padStart(2,'0')}-${String(date.getDate()).padStart(2,'0')}`;
$('#today').textContent=date.toLocaleDateString(undefined,{weekday:'short',month:'short',day:'numeric',year:'numeric'});
document.querySelectorAll('input[type=date]').forEach(input=>{input.value=today;input.max=today;});
function save(next){try{localStorage.setItem(key,JSON.stringify(next));state=next;render();return true;}catch{notify('Unable to save. Browser storage may be full or disabled. Export a backup before leaving.');return false;}}
const sorted=items=>items.slice().sort((a,b)=>b.date.localeCompare(a.date)||b.id-a.id);
const fmt=d=>new Date(d+'T12:00:00').toLocaleDateString(undefined,{month:'short',day:'numeric',year:'numeric'});
function render(){
 $('#workout-count').textContent=state.workouts.length;
 $('#minutes-count').textContent=state.workouts.reduce((n,w)=>n+w.minutes,0).toLocaleString();
 const weights=sorted(state.weights);$('#latest-weight').textContent=weights.length?`${weights[0].value} kg`:'—';
 $('#weight-change').textContent=weights.length>1?`${(weights[0].value-weights.at(-1).value).toFixed(1)} kg since first weigh-in`:weights.length?'Your starting point is set':'Log your first weigh-in';
 $('#goal-count').textContent=`${state.goals.filter(g=>goalProgress(g,state).percent===100).length} / ${state.goals.length}`;
 $('#workout-list').innerHTML=state.workouts.length?sorted(state.workouts).map(w=>`<div class="entry"><span class="entry-icon">↗</span><div class="entry-info"><strong>${escape(w.name)}</strong><small>${escape(w.type)} · ${fmt(w.date)}</small></div><span class="entry-value">${w.minutes} min</span><button class="remove" data-kind="workouts" data-id="${w.id}" aria-label="Delete ${escape(w.name)}">Delete</button></div>`).join(''):'<div class="empty">Your next chapter starts with one workout.<br>Log your first session above.</div>';
 $('#weight-list').innerHTML=weights.length?weights.map(w=>`<div class="entry"><span>${fmt(w.date)} · ${w.value} kg</span><button class="remove" data-kind="weights" data-id="${w.id}" aria-label="Delete weight from ${fmt(w.date)}">Delete</button></div>`).join(''):'<p>No weigh-ins yet.</p>';
 $('#goal-list').innerHTML=state.goals.length?state.goals.map(g=>{const p=goalProgress(g,state);return `<div class="goal"><div class="goal-top"><strong>${g.type==='weight'?'Reach '+g.target+' kg':g.target+(g.type==='workouts'?' workouts':' active minutes')}</strong><span>${p.percent}%</span></div><div class="track" role="progressbar" aria-label="Goal progress" aria-valuemin="0" aria-valuemax="100" aria-valuenow="${p.percent}"><div class="fill" style="width:${p.percent}%"></div></div><small class="hint">${p.current} ${g.type==='weight'?'kg currently':'logged'}${p.percent===100?' · Achieved!':''}</small><br><button class="remove" data-kind="goals" data-id="${g.id}" aria-label="Delete goal">Remove goal</button></div>`;}).join(''):'<div class="empty">Give your effort a destination.<br>Set your first fitness goal below.</div>';
 drawChart(weights.slice().reverse());
}
function drawChart(weights){
 if(!weights.length){$('#chart').innerHTML='<div class="empty">Your weight journey will appear here.<br>Add a weigh-in to get started.</div>';return;}
 const values=weights.map(w=>w.value),lo=Math.min(...values)-1,hi=Math.max(...values)+1;
 const x=i=>45+i/Math.max(1,weights.length-1)*430,y=v=>145-(v-lo)/(hi-lo)*120;
 const points=weights.map((w,i)=>`${x(i)},${y(w.value)}`).join(' ');
 $('#chart').innerHTML=`<svg viewBox="0 0 520 190" role="img" aria-label="Weight history from ${weights[0].value} to ${weights.at(-1).value} kilograms. Full values in weight history below.">${[lo,(lo+hi)/2,hi].map(v=>`<line x1="45" y1="${y(v)}" x2="475" y2="${y(v)}" stroke="#edf1e8"/><text x="0" y="${y(v)+4}" fill="#8b9986" font-size="10">${v.toFixed(1)}</text>`).join('')}<polyline points="${points}" fill="none" stroke="#8eaa70" stroke-width="3"/>${weights.map((w,i)=>`<circle cx="${x(i)}" cy="${y(w.value)}" r="4" fill="#739556"><title>${fmt(w.date)}: ${w.value} kg</title></circle>`).join('')}<text x="45" y="180" font-size="10" fill="#8b9986">${fmt(weights[0].date)}</text><text x="475" text-anchor="end" y="180" font-size="10" fill="#8b9986">${fmt(weights.at(-1).date)}</text></svg>`;
}
$('#workout-form').addEventListener('submit',e=>{e.preventDefault();const f=e.target,d=new FormData(f),name=d.get('name').trim();if(!name){notify('Enter a workout name.');return;}const workout={id:Date.now(),name,type:d.get('type'),minutes:Number(d.get('minutes')),date:d.get('date')};if(save({...state,workouts:[...state.workouts,workout]})){f.reset();f.elements.date.value=today;notify('Workout logged. Keep it going!');}});
$('#weight-form').addEventListener('submit',e=>{e.preventDefault();const d=new FormData(e.target),entry={id:Date.now(),value:Number(d.get('value')),date:d.get('date')};if(save({...state,weights:[...state.weights,entry]})){$('#weight-form').elements.value.value='';notify('Weight logged.');}});
$('#goal-form').addEventListener('submit',e=>{e.preventDefault();const d=new FormData(e.target),type=d.get('type'),target=Number(d.get('target'));if(type!=='weight'&&!Number.isInteger(target)){notify('Use a whole number for workouts or minutes.');return;}if(type==='weight'&&!state.weights.length){notify('Log your current weight before creating a weight goal.');return;}const goal={id:Date.now(),type,target,start:type==='weight'?sorted(state.weights)[0].value:0};if(save({...state,goals:[...state.goals,goal]})){e.target.reset();notify('Goal added. You’ve got this.');}});
document.addEventListener('click',e=>{const button=e.target.closest('button[data-kind]');if(!button)return;const kind=button.dataset.kind;if(confirm('Delete this entry?'))save({...state,[kind]:state[kind].filter(item=>String(item.id)!==button.dataset.id)});});
$('#export').addEventListener('click',()=>{const url=URL.createObjectURL(new Blob([JSON.stringify(state,null,2)],{type:'application/json'}));const link=document.createElement('a');link.href=url;link.download=`momentum-backup-${today}.json`;link.click();setTimeout(()=>URL.revokeObjectURL(url),1000);});
render();
