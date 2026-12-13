import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/features/backup/data/envelope.dart';

// Independently generated with Node crypto.pbkdf2Sync and createCipheriv.
// Salt 00..0f, IV 10..1b, 600000 iterations, AAD = 37-byte GLDT header.
const vector = 'R0xEVAEACSfAAAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaG2uPIJwAu115vQA33mQin5zULQ==';
const pass = 'Gold 💎';
void main(){
 test('interoperates with independent Node AES-256-GCM fixture',() async {
   expect(await Envelope.open(base64Decode(vector),pass),utf8.encode('{}'));
 });
 test('rejects wrong password, modified salt, payload and tag',() async {
   final bytes=base64Decode(vector);
   await expectLater(Envelope.open(bytes,'wrong'), throwsA(BackupIssue.authentication));
   for(final index in [9,37,bytes.length-1]){
     final changed=Uint8List.fromList(bytes);
     changed[index]^=1;
     await expectLater(Envelope.open(changed,pass), throwsA(BackupIssue.authentication));
   }
 },timeout:const Timeout(Duration(minutes:2)));
 test('refuses invalid magic, version, KDF, size and passphrases before derivation',()async{
   for(final index in [0,4,5]){
     final bytes=base64Decode(vector);
     bytes[index]^=1;
     await expectLater(Envelope.open(bytes,pass),throwsA(index==4?BackupIssue.version:BackupIssue.invalid));
   }
   await expectLater(Envelope.open(Uint8List(54),pass),throwsA(BackupIssue.invalid));
   await expectLater(Envelope.open(Uint8List(maxBackupBytes+1),pass),throwsA(BackupIssue.tooLarge));
   for(final password in ['','ي'*513]){
     await expectLater(Envelope.open(base64Decode(vector),password),throwsA(BackupIssue.passphrase));
   }
 });
 test('fresh random salt and nonce per export',()async{
   final a=await Envelope.seal(utf8.encode('{}'),pass);
   final b=await Envelope.seal(utf8.encode('{}'),pass);
   expect(a.sublist(9,25),isNot(b.sublist(9,25)));
   expect(a.sublist(25,37),isNot(b.sublist(25,37)));
   expect(await Envelope.open(a,pass),utf8.encode('{}'));
 },timeout:const Timeout(Duration(minutes:2)));
}
