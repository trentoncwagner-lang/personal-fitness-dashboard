export function goalProgress(goal, state) {
  const current = goal.type === 'workouts' ? state.workouts.length : goal.type === 'minutes' ? state.workouts.reduce((n,w)=>n+w.minutes,0) : (state.weights.slice().sort((a,b)=>b.date.localeCompare(a.date)||b.id-a.id)[0]?.value);
  if (current == null) return {current:0,percent:0};
  const fraction = goal.type === 'weight' ? (goal.start === goal.target ? (current === goal.target ? 1 : 0) : (current-goal.start)/(goal.target-goal.start)) : current/goal.target;
  return {current,percent:Math.max(0,Math.min(100,Math.round(fraction*100)))};
}
export function validState(s) {
 return s && ['workouts','weights','goals'].every(k=>Array.isArray(s[k])) && s.workouts.every(w=>typeof w.name==='string' && Number.isFinite(w.minutes)&&w.minutes>0&&validDate(w.date)) && s.weights.every(w=>Number.isFinite(w.value)&&w.value>0&&validDate(w.date)) && s.goals.every(g=>['weight','workouts','minutes'].includes(g.type)&&Number.isFinite(g.target)&&g.target>0&&(g.type!=='weight'||Number.isFinite(g.start)));
}
function validDate(d){return typeof d==='string'&&/^\d{4}-\d{2}-\d{2}$/.test(d)&&Number.isFinite(Date.parse(d));}
