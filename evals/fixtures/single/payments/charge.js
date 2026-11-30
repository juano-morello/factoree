export function charge(amount) {
  // Calls the card processor.
  return { ok: amount > 0 };
}
