const { z } = require('zod');

const email = z.string().trim().email().max(254).transform((value) => value.toLowerCase());
const password = z.string().min(12).max(128)
  .regex(/[a-z]/, 'Password must include a lowercase letter.')
  .regex(/[A-Z]/, 'Password must include an uppercase letter.')
  .regex(/[0-9]/, 'Password must include a number.')
  .regex(/[^A-Za-z0-9]/, 'Password must include a symbol.');

const registerSchema = z.object({
  name: z.string().trim().min(2).max(100),
  email,
  phone: z.string().regex(/^7\d{8}$/, 'Use a 9-digit Yemeni mobile number without the country code.'),
  password,
}).strict();

const emailOnlySchema = z.object({ email }).strict();
const emailCodeSchema = z.object({ email, code: z.string().regex(/^\d{6}$/) }).strict();
const loginSchema = z.object({ email, password: z.string().min(1).max(128) }).strict();
const resetSchema = z.object({ email, code: z.string().regex(/^\d{6}$/), newPassword: password }).strict();

module.exports = { emailCodeSchema, emailOnlySchema, loginSchema, registerSchema, resetSchema };
