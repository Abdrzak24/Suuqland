import type { PaymentInitRequest, PaymentInitResponse, PaymentProviderAdapter, PaymentVerificationResult } from './types';

/**
 * Official ZAAD Merchant API Adapter.
 * Requires verified Telesom ZAAD merchant credentials in server environment variables.
 * Never simulates payment success in production.
 */
export class ZaadPaymentAdapter implements PaymentProviderAdapter {
  readonly code = 'zaad' as const;

  private getConfig() {
    const merchantId = process.env.ZAAD_MERCHANT_ID;
    const apiKey = process.env.ZAAD_API_KEY;
    const webhookSecret = process.env.ZAAD_WEBHOOK_SECRET;
    if (!merchantId || !apiKey || !webhookSecret) {
      throw new Error('ZAAD credentials are not configured. Use ManualPaymentFallback for MVP.');
    }
    return { merchantId, apiKey, webhookSecret };
  }

  async initiatePayment(req: PaymentInitRequest): Promise<PaymentInitResponse> {
    this.getConfig();
    // Connect to official ZAAD server-to-server endpoint once credentials are provisioned.
    throw new Error(`ZAAD live API endpoint pending merchant onboarding for order ${req.orderId}`);
  }

  async verifyServerCallback(_rawBody: string, _signatureHeader: string): Promise<PaymentVerificationResult> {
    this.getConfig();
    // Implement HMAC-SHA256 verification against ZAAD_WEBHOOK_SECRET before marking payment confirmed.
    return { verified: false, providerReference: '' };
  }
}
