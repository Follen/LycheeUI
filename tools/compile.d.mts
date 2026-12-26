export type Config = {
  utilities: Record<string, string>
  themeDefaults: Record<string, string | number | boolean | number[]>
}
export type Declaration = { kind: 'utilities' | 'themeDefaults', name: string, value: unknown }
export type SlotRule = Record<string, Record<string, unknown>>
export type Branch = { base?: SlotRule, states?: Record<string, SlotRule>, when?: unknown }
export type Rule = Branch & { conditions?: Branch[], variants?: Record<string, Branch> }
export type Recipe = Rule & { slotKinds: Record<string, string> }
export type Query = { rule: Rule, invalidTargets?: Record<string, string>, error?: never } | { error: string, rule?: never, invalidTargets?: never }
export type Token = { type: 'color', default: number[] } | { type: 'number' | 'string' | 'boolean', default: number | string | boolean }
export type Member = { arguments: string, kind: 'widget' | 'method', file: string, line: number, slots?: Record<string, string> }
export type Catalog = {
  methods: Record<string, Pick<Member, 'arguments' | 'file' | 'line'>>,
  materials: Record<string, Record<string, string>>,
  abi: number, version: string, build: number, components: Record<string, Member>,
  aliases: Record<string, string>, tokens: Record<string, Token>, recipes: Record<string, Recipe>,
  sprites: Record<string, number>, properties: Record<string, string[]>, slots: Record<string, Record<string, boolean>>,
  utilities: {
    static: Record<string, unknown>, colors: Record<string, string>, radii: Record<string, string | number>,
    breakpoints: Record<string, string>, palette: Record<string, number[]>, colorSlots: string[],
    dimensions: string[], states: string[], combinations: string[]
  }
}
export type Diagnostic = { kind: 'hot' | 'dynamic' | 'invalid' | 'conflict', message: string, file: string, line: number, column: number }
export type Inspection = { keys: number, uses: number, rules: Map<string, Rule>, diagnostics: Diagnostic[], config: Config }
export function configFor(dir: string, records?: unknown[]): Config
export function catalog(config?: Config): Catalog
export function compile(keys: Iterable<string>, config?: Config, targets?: Map<string, Set<string>>): { entries: Map<string, Query> }
export function conflicts(key: string, entries: Map<string, Query>): string[]
export function inspectAddon(dir: string, lint: boolean): Inspection
