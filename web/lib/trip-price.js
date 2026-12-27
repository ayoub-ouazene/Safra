export function formatTripPrice(value, locale) {
  return new Intl.NumberFormat(locale, { numberingSystem: "latn", maximumFractionDigits: 2 }).format(Number(value));
}
