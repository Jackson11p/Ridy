import { CODE_LENGTH, RESEND_SECONDS } from './constants';

describe('auth constants', () => {
  it('fija el largo del código y la espera para reenviar', () => {
    expect(CODE_LENGTH).toBe(6);
    expect(RESEND_SECONDS).toBe(60);
  });
});
