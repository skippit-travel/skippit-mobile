import { Pressable, StyleSheet, Text, View } from 'react-native';
import { Check } from 'lucide-react-native';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';
import { setupSteps } from '@/utils/listing';
import type { ListingErrors, SetupStep } from '@/utils/shapes/listing-def';

type Props = { current: SetupStep; errors: ListingErrors; visited: SetupStep[]; disabled: boolean; onOpen: (step: SetupStep) => void };

const SetupSteps = ({ current, errors, visited, disabled, onOpen }: Props) => {
  const { t } = useI18n();
  return (
    <View style={styles.steps}>
      {setupSteps.map(({ step, title }, index) => {
        const failed = errors[step] !== undefined;
        const complete = visited.includes(step) && !failed;
        const active = step === current;
        return (
          <Pressable
            key={step}
            accessibilityRole="button"
            accessibilityLabel={t(title)}
            accessibilityState={{ selected: active, disabled }}
            accessibilityValue={{ text: failed ? t('listing.crew.step.error') : complete ? t('app.setup.complete') : undefined }}
            disabled={disabled}
            hitSlop={8}
            onPress={() => onOpen(step)}
            style={[styles.step, complete && styles.complete, failed && styles.failed, active && styles.active]}
          >
            {complete && !active ? (
              <Check size={18} color={colors.ink} />
            ) : (
              <Text style={[styles.label, failed && styles.failedLabel, active && styles.activeLabel]}>{failed ? '!' : index + 1}</Text>
            )}
          </Pressable>
        );
      })}
    </View>
  );
};

export default SetupSteps;

const styles = StyleSheet.create({
  steps: { flexDirection: 'row', gap: space(3), paddingBottom: space(6) },
  step: {
    width: 40,
    height: 40,
    alignItems: 'center',
    justifyContent: 'center',
    borderWidth: 1.5,
    borderColor: colors.line,
    borderRadius: 20,
    backgroundColor: colors.white,
  },
  complete: { borderColor: colors.tintStrong, backgroundColor: colors.tintStrong },
  failed: { borderColor: colors.danger, backgroundColor: colors.dangerTint },
  active: { borderColor: colors.ink, backgroundColor: colors.ink },
  label: { fontFamily: fonts.sansBold, fontSize: 16, color: colors.muted },
  failedLabel: { color: colors.danger },
  activeLabel: { color: colors.white },
});
