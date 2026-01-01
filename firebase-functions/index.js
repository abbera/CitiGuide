// Firebase Cloud Functions Index
// This file exports all Cloud Functions

const sendOtpEmail = require('./send-otp-email');
const sendPasswordResetEmail = require('./send-password-reset-email');

// Export all functions
exports.sendOtpEmail = sendOtpEmail.sendOtpEmail;
exports.sendPasswordResetEmail = sendPasswordResetEmail.sendPasswordResetEmail;

