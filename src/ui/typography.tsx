import React from 'react';
import { StyleSheet, Text, TextProps, TextStyle } from 'react-native';

type FontWeight =
  | 'normal'
  | 'bold'
  | '100'
  | '200'
  | '300'
  | '400'
  | '500'
  | '600'
  | '700'
  | '800'
  | '900';

type TypographyVariant = 'heading1' | 'heading2' | 'body' | 'label' | 'caption';

type VariantStyles = Record<TypographyVariant, TextStyle>;

interface TypographyProps extends TextProps {
  children: React.ReactNode;
  fontWeight?: FontWeight;
  variant?: TypographyVariant;
}

const styles = StyleSheet.create<VariantStyles>({
  heading1: {
    fontSize: 28,
    lineHeight: 34,
    fontWeight: '700',
    letterSpacing: -0.2,
  },
  heading2: {
    fontSize: 24,
    lineHeight: 30,
    fontWeight: '600',
    letterSpacing: -0.2,
  },
  body: {
    fontSize: 16,
    lineHeight: 22,
    fontWeight: '400',
    letterSpacing: -0.1,
  },
  label: {
    fontSize: 14,
    lineHeight: 18,
    fontWeight: '600',
    letterSpacing: 0.2,
  },
  caption: {
    fontSize: 12,
    lineHeight: 16,
    fontWeight: '400',
    color: '#6b7280',
    letterSpacing: 0.1,
  },
});

const Typography = ({
  children,
  fontWeight,
  style,
  variant = 'body',
  ...textProps
}: TypographyProps) => {
  const variantStyle = styles[variant];

  return (
    <Text
      {...textProps}
      style={[variantStyle, fontWeight ? { fontWeight } : null, style]}
    >
      {children}
    </Text>
  );
};

export type { TypographyVariant, FontWeight, TypographyProps };
export default Typography;
