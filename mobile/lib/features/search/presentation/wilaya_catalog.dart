import 'package:flutter/foundation.dart';

@immutable
class WilayaOption {
  const WilayaOption(this.code, this.name);
  final String code;
  final String name;
  String get label => '$code - $name';
}

const wilayaCatalog = <WilayaOption>[
  WilayaOption('01', 'Adrar'),
  WilayaOption('02', 'Chlef'),
  WilayaOption('03', 'Laghouat'),
  WilayaOption('04', 'Oum El Bouaghi'),
  WilayaOption('05', 'Batna'),
  WilayaOption('06', 'Béjaïa'),
  WilayaOption('07', 'Biskra'),
  WilayaOption('08', 'Béchar'),
  WilayaOption('09', 'Blida'),
  WilayaOption('10', 'Bouira'),
  WilayaOption('11', 'Tamanrasset'),
  WilayaOption('12', 'Tébessa'),
  WilayaOption('13', 'Tlemcen'),
  WilayaOption('14', 'Tiaret'),
  WilayaOption('15', 'Tizi Ouzou'),
  WilayaOption('16', 'Alger'),
  WilayaOption('17', 'Djelfa'),
  WilayaOption('18', 'Jijel'),
  WilayaOption('19', 'Sétif'),
  WilayaOption('20', 'Saïda'),
  WilayaOption('21', 'Skikda'),
  WilayaOption('22', 'Sidi Bel Abbès'),
  WilayaOption('23', 'Annaba'),
  WilayaOption('24', 'Guelma'),
  WilayaOption('25', 'Constantine'),
  WilayaOption('26', 'Médéa'),
  WilayaOption('27', 'Mostaganem'),
  WilayaOption('28', "M'Sila"),
  WilayaOption('29', 'Mascara'),
  WilayaOption('30', 'Ouargla'),
  WilayaOption('31', 'Oran'),
  WilayaOption('32', 'El Bayadh'),
  WilayaOption('33', 'Illizi'),
  WilayaOption('34', 'Bordj Bou Arréridj'),
  WilayaOption('35', 'Boumerdès'),
  WilayaOption('36', 'El Tarf'),
  WilayaOption('37', 'Tindouf'),
  WilayaOption('38', 'Tissemsilt'),
  WilayaOption('39', 'El Oued'),
  WilayaOption('40', 'Khenchela'),
  WilayaOption('41', 'Souk Ahras'),
  WilayaOption('42', 'Tipaza'),
  WilayaOption('43', 'Mila'),
  WilayaOption('44', 'Aïn Defla'),
  WilayaOption('45', 'Naâma'),
  WilayaOption('46', 'Aïn Témouchent'),
  WilayaOption('47', 'Ghardaïa'),
  WilayaOption('48', 'Relizane'),
  WilayaOption('49', 'Timimoun'),
  WilayaOption('50', 'Bordj Badji Mokhtar'),
  WilayaOption('51', 'Ouled Djellal'),
  WilayaOption('52', 'Béni Abbès'),
  WilayaOption('53', 'In Salah'),
  WilayaOption('54', 'In Guezzam'),
  WilayaOption('55', 'Touggourt'),
  WilayaOption('56', 'Djanet'),
  WilayaOption('57', "El M'Ghair"),
  WilayaOption('58', 'El Meniaa'),
];

String wilayaName(String? code) =>
    wilayaCatalog.where((x) => x.code == code).firstOrNull?.name ??
    code ??
    'Any wilaya';
