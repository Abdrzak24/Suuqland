import type { PaymentInitRequest, PaymentInitResponse, PaymentProviderAdapter, PaymentVerificationResult } from './types';

/**
 * Official eDahab Merchant API Adapter (Somtel).
 * Strictly enforces server-side verification; never simulates payment success.
 */
export class EdahabPaymentAdapter implements PaymentProviderAdapter {
  readonly code = 'edahab' as const;

  private getConfig() {
    const apiKey = process.env.EDAHAB_API_KEY;
    const secretKey = process.env.EDAHAB_SECRET_KEY;
    if (!apiKey || !secretKey) {
      throw new Error('eDahab credentials are not configured. Use ManualPaymentFallback for MVP.');
    }
    return { apiKey, secretKey };
  }

  async initiatePayment(req: PaymentInitRequest): Promise<PaymentInitResponse> {
    this.getConfig();
    throw new Error(`eDahab live API endpoint pending merchant onboarding for order ${req.orderId}`);
  }

  async verifyServerCallback(_rawBody: string, _signatureHeader: string): Promise<PaymentVerificationResult> {
    this.getConfig();
    return { verified: false, providerReference: '' };
  }
}
