import type { PaymentInitRequest, PaymentInitResponse, PaymentProviderAdapter, PaymentVerificationResult } from './types';

/**
 * Official WAAFI Pay Merchant API Adapter.
 * Strictly enforces server-side verification; never simulates payment success.
 */
export class WaafiPaymentAdapter implements PaymentProviderAdapter {
  readonly code = 'waafi' as const;

  private getConfig() {
    const merchantUid = process.env.WAAFI_MERCHANT_UID;
    const apiUserId = process.env.WAAFI_API_USER_ID;
    const apiKey = process.env.WAAFI_API_KEY;
    if (!merchantUid || !apiUserId || !apiKey) {
      throw new Error('WAAFI credentials are not configured. Use ManualPaymentFallback for MVP.');
    }
    return { merchantUid, apiUserId, apiKey };
  }

  async initiatePayment(req: PaymentInitRequest): Promise<PaymentInitResponse> {
    this.getConfig();
    throw new Error(`WAAFI live API endpoint pending merchant onboarding for order ${req.orderId}`);
  }

  async verifyServerCallback(_rawBody: string, _signatureHeader: string): Promise<PaymentVerificationResult> {
    this.getConfig();
    return { verified: false, providerReference: '' };
  }
}
