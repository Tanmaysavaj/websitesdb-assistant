# Gate test fixtures

## Valid G1 entry
gate: G1
decision: approve
ticket: TST-1
words: approve G1 TST-1
timestamp: 2026-12-07T12:31:05-05:00
artifact: interpretation.md
artifact_sha256: e89ccc73e213c632e0822b2ec5b5116fcf084779611574bf2952a2fbd61cee22
fingerprint: api=0e06ce75571596f0cfc87fc068b1c23e629b77a0d52e0bb3abf097f6271e71ee frontend=a3703013e8a3a14a2406b30d27032572d8bea79a8166534d077d28d9f85b1d36 infra=bb1f85c57ec6277ae8019ce0e3b1c76a46575e95da75b714eae080b6afd1cc9d

## Valid G2 entry
gate: G2
decision: approve
ticket: TST-1
words: approve G2 TST-1
timestamp: 2026-12-07T12:35:10-05:00
artifact: investigation.md
artifact_sha256: bb29132013f0b9b155ea9e2ff3bc2d13425e555fd6729701697ac6f8d84c9169
fingerprint: api=0e06ce75571596f0cfc87fc068b1c23e629b77a0d52e0bb3abf097f6271e71ee frontend=a3703013e8a3a14a2406b30d27032572d8bea79a8166534d077d28d9f85b1d36 infra=bb1f85c57ec6277ae8019ce0e3b1c76a46575e95da75b714eae080b6afd1cc9d

## Artifact SHA-256 mismatch: saved file differs from recorded SHA
gate: G1
decision: approve
ticket: TST-2
words: approve G1 TST-2
timestamp: 2026-12-07T12:40:15-05:00
artifact: interpretation.md
artifact_sha256: 0000000000000000000000000000000000000000000000000000000000000000
fingerprint: api=0e06ce75571596f0cfc87fc068b1c23e629b77a0d52e0bb3abf097f6271e71ee frontend=a3703013e8a3a14a2406b30d27032572d8bea79a8166534d077d28d9f85b1d36 infra=bb1f85c57ec6277ae8019ce0e3b1c76a46575e95da75b714eae080b6afd1cc9d

## Reject entry
gate: G2
decision: reject
ticket: TST-3
words: reject G2 TST-3: needs clarification
timestamp: 2026-12-07T12:45:20-05:00
artifact: investigation.md
artifact_sha256: 6babf2a89e0a2d5058f6c1cdbb01ed5ad58d43d61baf94d7409be4d808b146d4
fingerprint: api=0e06ce75571596f0cfc87fc068b1c23e629b77a0d52e0bb3abf097f6271e71ee frontend=a3703013e8a3a14a2406b30d27032572d8bea79a8166534d077d28d9f85b1d36 infra=bb1f85c57ec6277ae8019ce0e3b1c76a46575e95da75b714eae080b6afd1cc9d

## TST-4 G2 revise and final approval
gate: G1
decision: approve
ticket: TST-4
words: approve G1 TST-4
timestamp: 2026-12-07T14:36:00-05:00
artifact: interpretation-revised.md
artifact_sha256: c8ced60f82f4d828924822974c675d170da37e277c7873a4e93c67ca7dd2fe2d
fingerprint: api=0e06ce75571596f0cfc87fc068b1c23e629b77a0d52e0bb3abf097f6271e71ee frontend=a3703013e8a3a14a2406b30d27032572d8bea79a8166534d077d28d9f85b1d36 infra=bb1f85c57ec6277ae8019ce0e3b1c76a46575e95da75b714eae080b6afd1cc9d

gate: G2
decision: revise
ticket: TST-4
words: revise G2 TST-4: incorporate feedback
timestamp: 2026-12-07T14:45:00-05:00
artifact: investigation-initial.md
artifact_sha256: 375d5f876c16c2202adb7d5413941a23e5b34b4b024f83f2ca545ea92eaa7dbe
fingerprint: api=0e06ce75571596f0cfc87fc068b1c23e629b77a0d52e0bb3abf097f6271e71ee frontend=a3703013e8a3a14a2406b30d27032572d8bea79a8166534d077d28d9f85b1d36 infra=bb1f85c57ec6277ae8019ce0e3b1c76a46575e95da75b714eae080b6afd1cc9d

gate: G2
decision: approve
ticket: TST-4
words: approve G2 TST-4
timestamp: 2026-12-07T14:55:00-05:00
artifact: investigation.md
artifact_sha256: 69510b1cc701abceea928971e13263ca243b551984247dd7f29c6bc64bd93183
fingerprint: api=0e06ce75571596f0cfc87fc068b1c23e629b77a0d52e0bb3abf097f6271e71ee frontend=a3703013e8a3a14a2406b30d27032572d8bea79a8166534d077d28d9f85b1d36 infra=bb1f85c57ec6277ae8019ce0e3b1c76a46575e95da75b714eae080b6afd1cc9d

## Words that are not the exact phrase
gate: G3
decision: approve
ticket: TST-5
words: approved G3 TST-5
timestamp: 2026-12-07T12:55:30-05:00
artifact: plan.md
artifact_sha256: bbcdaffc30f12d013a068221cab0d0421d79c0495f2f326426717de180065a95
fingerprint: api=0e06ce75571596f0cfc87fc068b1c23e629b77a0d52e0bb3abf097f6271e71ee frontend=a3703013e8a3a14a2406b30d27032572d8bea79a8166534d077d28d9f85b1d36 infra=bb1f85c57ec6277ae8019ce0e3b1c76a46575e95da75b714eae080b6afd1cc9d

## Malformed line (missing colon after gate field name)
gate G4
decision: approve
ticket: TST-6
words: approve G4 TST-6
timestamp: 2026-12-07T13:00:35-05:00
artifact: scope.md
artifact_sha256: bb0b37cf96429d1d11cae11ca2b9a598685978e5e0dc11a566a47297a4c1a9ef
fingerprint: api=0e06ce75571596f0cfc87fc068b1c23e629b77a0d52e0bb3abf097f6271e71ee frontend=a3703013e8a3a14a2406b30d27032572d8bea79a8166534d077d28d9f85b1d36 infra=bb1f85c57ec6277ae8019ce0e3b1c76a46575e95da75b714eae080b6afd1cc9d
