const COLORS = {
  GREEN: {
    GREEN30: '#52D99A',
    GREEN50: '#45BF86',
    GREEN80: '#387357',
  },
  GRAY: {
    GRAY5: '#0D0D0D',
    GRAY25: '#1D1A16',
    GRAY30: '#202020',
    GRAY55: '#363636',
    GRAY85: '#D9D9D9',
  },
  WHITE: '#EFEFEF',
  BLACK: '#19181D',
} as const;

export type ColorToken = typeof COLORS;

export { COLORS };
