export const reportCategories = {
  safety: 'Safety concern', misleading_listing: 'Misleading trip information',
  payment: 'Payment or refund', conduct: 'Agency conduct', other: 'Other concern',
};
export const reportStatuses = { open: 'Open', reviewing: 'In review', resolved: 'Resolved', dismissed: 'Dismissed' };
export function reportDate(value) {
  return new Intl.DateTimeFormat('en-GB', {
    day: 'numeric', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit', timeZone: 'Africa/Algiers',
  }).format(new Date(value));
}
