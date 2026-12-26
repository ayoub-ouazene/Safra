import '../../data/models/trip_coordinates.dart';
import '../agency/agency_catalogs.dart';

const algeriaMapCenter = (latitude: 31.5, longitude: 3.0);

// Approximate seats of the wilayas in the bundled catalog. These points only
// position the camera. A pin is saved only after the user chooses a location.
const _seats = <String, (double, double)>{
  '01': (27.87, -0.29),
  '02': (36.17, 1.33),
  '03': (33.80, 2.87),
  '04': (35.88, 7.11),
  '05': (35.56, 6.17),
  '06': (36.75, 5.06),
  '07': (34.85, 5.73),
  '08': (31.62, -2.22),
  '09': (36.47, 2.83),
  '10': (36.38, 3.90),
  '11': (22.79, 5.52),
  '12': (35.40, 8.12),
  '13': (34.88, -1.32),
  '14': (35.37, 1.32),
  '15': (36.72, 4.05),
  '16': (36.75, 3.06),
  '17': (34.67, 3.25),
  '18': (36.82, 5.77),
  '19': (36.19, 5.41),
  '20': (34.83, 0.15),
  '21': (36.88, 6.91),
  '22': (35.19, -0.64),
  '23': (36.90, 7.77),
  '24': (36.46, 7.43),
  '25': (36.36, 6.61),
  '26': (36.27, 2.75),
  '27': (35.93, 0.09),
  '28': (35.71, 4.54),
  '29': (35.40, 0.14),
  '30': (31.95, 5.32),
  '31': (35.70, -0.63),
  '32': (33.68, 1.02),
  '33': (26.51, 8.48),
  '34': (36.07, 4.76),
  '35': (36.76, 3.48),
  '36': (36.77, 8.31),
  '37': (27.67, -8.15),
  '38': (35.61, 1.81),
  '39': (33.37, 6.86),
  '40': (35.44, 7.14),
  '41': (36.29, 7.95),
  '42': (36.59, 2.45),
  '43': (36.45, 6.26),
  '44': (36.26, 1.97),
  '45': (33.27, -0.31),
  '46': (35.30, -1.14),
  '47': (32.49, 3.67),
  '48': (35.74, 0.56),
  '49': (29.26, 0.23),
  '50': (21.33, 0.96),
  '51': (34.43, 5.06),
  '52': (30.13, -2.17),
  '53': (27.20, 2.48),
  '54': (19.57, 5.77),
  '55': (33.10, 6.07),
  '56': (24.55, 9.48),
  '57': (33.95, 5.92),
  '58': (30.58, 2.88),
};

TripCoordinates? wilayaMapCenter(String? code) {
  final seat = _seats[code];
  return seat == null ? null : (latitude: seat.$1, longitude: seat.$2);
}

/// The bundled coordinates identify administrative seats, not arbitrary towns.
bool matchesWilayaSeat(String city, AgencyCatalogOption wilaya) {
  final name = city.trim().toLowerCase();
  if (name.isEmpty) return false;
  return [
    wilaya.label,
    wilaya.labelAr,
    wilaya.labelFr,
    if (wilaya.code == '16') 'Algiers',
  ].any((alias) => alias?.toLowerCase() == name);
}

double wilayaRegionalZoom(String code) =>
    const {
      '01',
      '03',
      '08',
      '11',
      '30',
      '32',
      '33',
      '37',
      '45',
      '49',
      '50',
      '52',
      '53',
      '54',
      '56',
      '58',
    }.contains(code)
    ? 6
    : 8;
