; RUN: llc -mtriple=riscv64 -mcpu=bdl-v1-mini -mattr=+xbdlztt,+xbdlevt,-c,-relax -verify-machineinstrs < %s | FileCheck %s

declare void @llvm.riscv.bdl.ztt.msettyp(i32, i64)
declare void @llvm.riscv.bdl.ztt.mls.st(i32, ptr, i64)

; Verify that every XBDLZTT RVM instruction immediately preceding a scalar store
; is separated by a `nop` (`addi x0, x0, 0`) to avoid the Dev E6 dual-issue
; RVM+store deadlock erratum.
; CHECK-LABEL: test_rvm_before_scalar_store:
; CHECK: bdl.msettyp
; CHECK-NEXT: nop
; CHECK-NEXT: sd
; CHECK: bdl.mls.st
; CHECK-NEXT: nop
; CHECK-NEXT: sd
define void @test_rvm_before_scalar_store(ptr %dst, i64 %ty, ptr %spm, i64 %stride, i64 %val) {
entry:
  call void @llvm.riscv.bdl.ztt.msettyp(i32 3, i64 %ty)
  store volatile i64 %val, ptr %dst, align 8
  call void @llvm.riscv.bdl.ztt.mls.st(i32 1, ptr %spm, i64 %stride)
  store volatile i64 %ty, ptr %dst, align 8
  ret void
}

define void @test_evt_only_m_arrive_before_store(ptr %p, i64 %v) "target-features"="+xbdlevt,-xbdlztt" {
; CHECK-LABEL: test_evt_only_m_arrive_before_store:
; CHECK:       bdl.m.arrive 2
; CHECK-NEXT:  nop
; CHECK-NEXT:  sd
  call void @llvm.riscv.bdl.rvm.arrive(i32 2)
  store volatile i64 %v, ptr %p, align 8
  ret void
}
declare void @llvm.riscv.bdl.rvm.arrive(i32 immarg)
