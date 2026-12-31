; RUN: llc -mtriple=riscv64 -mcpu=bdl-v1-mini -O2 -verify-machineinstrs < %s \
; RUN:   | FileCheck %s

; 1. Verify RISCVInsertVSETVLI never mutates e16,m1 -> e8,mf2 on <32 x i8> lane-0
;    extract/insert after bdl.vcvtm.scale (BdlMoeGroupedGemmOperator regression).
define <32 x i8> @test_no_frac_lmul_after_vcvtm_scale(<16 x bfloat> %bf, ptr %out) #0 {
; CHECK-LABEL: test_no_frac_lmul_after_vcvtm_scale:
; CHECK-NOT:   mf2
; CHECK-NOT:   mf4
; CHECK-NOT:   mf8
; CHECK:       bdl.vcvtm.scale.fp4
; CHECK-NOT:   mf2
; CHECK-NOT:   mf4
; CHECK-NOT:   mf8
; CHECK:       vmv.x.s
; CHECK-NOT:   mf2
; CHECK-NOT:   mf4
; CHECK-NOT:   mf8
; CHECK:       vmv.s.x
; CHECK-NOT:   mf2
; CHECK-NOT:   mf4
; CHECK-NOT:   mf8
; CHECK:       ret
  %sc = call <32 x i8> @llvm.riscv.bdl.vcvtm.scale.v32i8.v16bf16(i32 0, <16 x bfloat> %bf, i64 1)
  %b0 = extractelement <32 x i8> %sc, i64 0
  %is0 = icmp eq i8 %b0, 0
  %eff = select i1 %is0, i8 127, i8 %b0
  store i8 %eff, ptr %out, align 1
  %res = insertelement <32 x i8> %sc, i8 %eff, i64 0
  ret <32 x i8> %res
}

; 2. Verify memcpy / memset under +xbdlrvv stay scalar (never emit RVV vle/vse
;    which would deadlock E6-private DTCM stack or ITCM .rodata).
define void @test_scalar_only_memcpy_memset(ptr %dst, ptr %src) #0 {
; CHECK-LABEL: test_scalar_only_memcpy_memset:
; CHECK-NOT:   vle
; CHECK-NOT:   vse
; CHECK:       sd
  call void @llvm.memcpy.p0.p0.i64(ptr align 8 %dst, ptr align 8 %src, i64 128, i1 false)
  call void @llvm.memset.p0.i64(ptr align 8 %dst, i8 0, i64 128, i1 false)
  ret void
}

declare <32 x i8> @llvm.riscv.bdl.vcvtm.scale.v32i8.v16bf16(i32, <16 x bfloat>, i64)
declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg)
declare void @llvm.memset.p0.i64(ptr writeonly captures(none), i8, i64, i1 immarg)

attributes #0 = { nounwind vscale_range(4,4) }
