const saltLength = 16;
const keyLength = 256;

const radix = 16;

const pbkdf2Iterations = 600000;
const pbkdf2Bits = 256;

const byteStreamMin = 1;
const byteStreamLimit = keyLength;
const byteStreamMax = byteStreamLimit - 1;