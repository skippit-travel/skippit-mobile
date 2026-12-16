import { Platform, StyleSheet, Text, View } from 'react-native';
import MapView, { Marker } from 'react-native-maps';
import { MapPin } from 'lucide-react-native';
import { colors, fonts, radius, space } from '@/styles/theme';
import { config } from '@/utils/config';

type Props = { name: string; latitude?: number; longitude?: number };

const mapsAvailable = Platform.OS === 'ios' || config.androidMapsEnabled;

const LocationMap = ({ name, latitude, longitude }: Props) => {
  if (!mapsAvailable || latitude === undefined || longitude === undefined) {
    return (
      <View style={styles.fallback}>
        <MapPin size={22} color={colors.marine} />
        <Text style={styles.name}>{name}</Text>
      </View>
    );
  }
  return (
    <MapView
      accessibilityLabel={name}
      style={styles.frame}
      initialRegion={{ latitude, longitude, latitudeDelta: 0.4, longitudeDelta: 0.4 }}
      liteMode
      scrollEnabled={false}
      zoomEnabled={false}
      rotateEnabled={false}
      pitchEnabled={false}
    >
      <Marker coordinate={{ latitude, longitude }} title={name} />
    </MapView>
  );
};

export default LocationMap;

const styles = StyleSheet.create({
  frame: { height: 220, overflow: 'hidden', borderRadius: radius.panel },
  fallback: { flexDirection: 'row', alignItems: 'center', gap: space(2), padding: space(4) },
  name: { flex: 1, fontFamily: fonts.display, fontSize: 17, color: colors.ink },
});
