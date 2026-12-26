export type Usage =
  | { kind: 'static', value: string, target?: string }
  | { kind: 'hot' | 'dynamic', message: string, target?: string }
  | { kind: 'utilities' | 'themeDefaults', name: string, value?: unknown }
export type SourceRecord = Usage & { file: string, line: number, column: number }
export function scanAddon(directory: string, declarations?: boolean): SourceRecord[]
export function scanSource(source: string, file?: string, declarations?: boolean): SourceRecord[]
