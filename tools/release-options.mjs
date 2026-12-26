// Keep the release CLI and the commands shown in both manuals in sync.
import { parseArgs } from 'node:util'

const targets=['sdk','skill','all','check','preflight']
const options={
  out:{type:'string'}, tag:{type:'string'}, 'installed-skill':{type:'string'}, freeze:{type:'boolean'},
  ...Object.fromEntries(targets.map(name=>[name,{type:'boolean'}])),
}

export function parseRelease(args) {
  const result=parseArgs({options,args})
  const {values}=result
  if (targets.filter(name=>values[name]).length>1 || (values.check||values.preflight)&&values.freeze)
    throw Error('Choose one release target. --check and --preflight are read-only.')
  if (values.tag!==undefined && (!values.freeze || !/^v\d+\.\d+\.\d+$/.test(values.tag)))
    throw Error('--tag requires --freeze and an exact release tag such as v2.0.1')
  for (const field of ['out','installed-skill']) {
    if (values[field]!==undefined && !values[field].trim()) throw Error('Expected a directory for --'+field)
  }
  return result
}
