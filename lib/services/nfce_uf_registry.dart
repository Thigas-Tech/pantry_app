/// UF (state) helpers and the per-UF public NFC-e consulta endpoints.
///
/// The primary fetch path uses the QR Code URL itself (it already points at
/// the right portal and does not require a CAPTCHA); this registry is the
/// best-effort fallback for fetching by access key only. The table mirrors
/// the official ENCAT list (nfce.encat.org) and can be updated over time.
library;

/// IBGE state code → UF sigla.
const Map<int, String> ibgeToUf = {
  11: 'RO',
  12: 'AC',
  13: 'AM',
  14: 'RR',
  15: 'PA',
  16: 'AP',
  17: 'TO',
  21: 'MA',
  22: 'PI',
  23: 'CE',
  24: 'RN',
  25: 'PB',
  26: 'PE',
  27: 'AL',
  28: 'SE',
  29: 'BA',
  31: 'MG',
  32: 'ES',
  33: 'RJ',
  35: 'SP',
  41: 'PR',
  42: 'SC',
  43: 'RS',
  50: 'MS',
  51: 'MT',
  52: 'GO',
  53: 'DF',
};

/// Derives the UF sigla from the first two digits of a 44-digit access key.
String? ufFromChave(String chave) {
  if (chave.length != 44) return null;
  return ibgeToUf[int.tryParse(chave.substring(0, 2)) ?? -1];
}

/// SVRS (Sefaz Virtual do RS) hosts the public NFC-e consulta for most states:
/// AC, AL, AP, CE, DF, ES, PA, PB, PI, RJ, RN, RO, RR, SC, SE, TO.
const String svrsConsultaBase =
    'https://dfe-portal.svrs.rs.gov.br/NFCe/NFCeConsultaPublica.aspx';

/// States with their own consulta portals (ENCAT table, best-effort).
const Map<String, String> _ufConsultaOverrides = {
  'SP':
      'https://www.nfce.fazenda.sp.gov.br/NFCeConsultaPublica/Paginas/ConsultaPublica.aspx',
  'MT': 'https://www.sefaz.mt.gov.br/nfce/consultanfce',
  'PR': 'https://www.fazenda.pr.gov.br/nfce/consultar',
  'MS': 'https://www.sefaz.ms.gov.br/nfce/consultar',
  'BA': 'https://www.sefaz.ba.gov.br/nfce/consultar',
  'GO': 'https://www.sefaz.go.gov.br/nfce/consultar',
  'AM': 'https://www.sefaz.am.gov.br/nfce/consultar',
  'MA': 'https://www.sefaz.ma.gov.br/nfce/consultar',
  'PE': 'https://www.sefaz.pe.gov.br/nfce/consultar',
  'MG': 'https://www.fazenda.mg.gov.br/nfce/consultar',
};

/// Base consulta URL for [uf] (SVRS by default).
String consultaBaseUrl(String uf) =>
    _ufConsultaOverrides[uf] ?? svrsConsultaBase;

/// Builds the chave-only consulta URL for [uf] (may require a CAPTCHA on some
/// portals — the full QR URL path is preferred and never persisted).
String consultaUrlForChave(String uf, String chave) =>
    '${consultaBaseUrl(uf)}?chNFe=$chave';
