const saltLength = 16;
const keyLength = 256;
const byteRange = 256;
const hashStrLength = 64;
const formatedSaltStrLength = 39;

const radix = 16;

const pbkdf2Iterations = 600000;
const pbkdf2Bits = 256;

const byteStreamMin = 1;
const byteStreamLimit = byteRange;
const byteStreamMax = byteStreamLimit - 1;