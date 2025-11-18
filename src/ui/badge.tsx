import { COLORS } from '@/constants/colors';
import Typography from '@/ui/typography';
import { StyleSheet, useColorScheme, View } from 'react-native';

interface BadgeProps {
  isActive?: boolean;
  label: string;
}

const Badge = ({ isActive, label }: BadgeProps) => {
  const isDarkMode = useColorScheme() === 'dark';

  const textColor = isActive
    ? COLORS.GRAY.GRAY5
    : isDarkMode
    ? COLORS.GRAY.GRAY85
    : COLORS.BLACK;
  const backgroundColor = isActive
    ? COLORS.GREEN.GREEN30
    : isDarkMode
    ? COLORS.GRAY.GRAY5
    : COLORS.WHITE;
  const borderColor = isActive ? COLORS.GREEN.GREEN30 : COLORS.GRAY.GRAY85;

  return (
    <View
      style={[
        styles.container,
        styles.border,
        { backgroundColor, borderColor },
      ]}
    >
      <Typography
        variant="label"
        fontWeight={isActive ? '600' : '400'}
        style={{ color: textColor }}
      >
        {label}
      </Typography>
    </View>
  );
};

export default Badge;

const styles = StyleSheet.create({
  container: {
    borderRadius: 120,
    minHeight: 34,
    paddingTop: 9,
    paddingHorizontal: 14,
    paddingBottom: 10,
  },
  border: {
    borderWidth: 1,
  },
});
