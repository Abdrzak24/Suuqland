import type { PaymentMethodCode } from './types';

export interface ManualPaymentSubmission {
  orderId: string;
  provider: PaymentMethodCode;
  payerPhone: string;
  transactionReference: string;
  amountUsd: number;
}

/**
 * MVP Manual Payment Confirmation Fallback.
 * Records the customer's ZAAD/eDahab/WAAFI transaction reference as `pending_verification`.
 * Only an authenticated administrator can transition the payment to `confirmed` after reconciliation.
 */
export function buildManualPaymentRecord(input: ManualPaymentSubmission) {
  if (!input.transactionReference.trim() || input.transactionReference.trim().length < 5) {
    throw new Error('A valid mobile money transaction reference is required.');
  }
  return {
    order_id: input.orderId,
    provider: `manual_${input.provider}`,
    status: 'pending_verification' as const,
    amount_usd: input.amountUsd,
    payer_phone: input.payerPhone.trim(),
    provider_reference: input.transactionReference.trim().toUpperCase(),
  };
}
