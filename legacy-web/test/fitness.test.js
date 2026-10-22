import {test} from 'node:test';
import assert from 'node:assert/strict';
import {goalProgress,validState} from '../fitness.js';
const state={workouts:[{name:'Run',minutes:30,date:'2026-01-01'}],weights:[{id:1,date:'2026-01-01',value:80},{id:2,date:'2026-02-01',value:75}],goals:[]};
test('activity goals count logged activity and cap at completion',()=>{assert.deepEqual(goalProgress({type:'workouts',target:2},state),{current:1,percent:50});assert.equal(goalProgress({type:'minutes',target:20},state).percent,100);});
test('weight loss and weight gain use latest dated weight',()=>{assert.equal(goalProgress({type:'weight',start:80,target:70},state).percent,50);assert.equal(goalProgress({type:'weight',start:70,target:80},state).percent,50);});
test('weight goal without data is not complete',()=>{assert.equal(goalProgress({type:'weight',start:80,target:70},{...state,weights:[]}).percent,0);});
test('stored data validates and rejects invalid entries',()=>{assert.equal(validState(state),true);assert.equal(Boolean(validState({})),false);assert.equal(validState({...state,weights:[{value:-1,date:'invalid'}]}),false);});
