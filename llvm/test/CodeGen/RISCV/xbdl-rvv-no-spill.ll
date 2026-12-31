; RUN: not llc -mtriple=riscv64 -mcpu=bdl-v1-mini -O2 < %s -o /dev/null 2>&1 \
; RUN:   | FileCheck %s

; CHECK: XBDLRVV forbids RVV vector register spills or reloads to DTCM stack

; Force >32 physical VRF registers live simultaneously (6 x LMUL=8 = 48 regs).
define void @test_rvv_spill_rejected(ptr %p0, ptr %p1, ptr %p2, ptr %p3, ptr %p4, ptr %p5, ptr %out) #0 {
  %v0 = load volatile <64 x float>, ptr %p0, align 32
  %v1 = load volatile <64 x float>, ptr %p1, align 32
  %v2 = load volatile <64 x float>, ptr %p2, align 32
  %v3 = load volatile <64 x float>, ptr %p3, align 32
  %v4 = load volatile <64 x float>, ptr %p4, align 32
  %v5 = load volatile <64 x float>, ptr %p5, align 32
  %s01 = fadd <64 x float> %v0, %v1
  %s23 = fadd <64 x float> %v2, %v3
  %s45 = fadd <64 x float> %v4, %v5
  %a = fmul <64 x float> %s01, %v0
  %b = fmul <64 x float> %s23, %v1
  %c = fmul <64 x float> %s45, %v2
  %d = fadd <64 x float> %a, %v3
  %e = fadd <64 x float> %b, %v4
  %f = fadd <64 x float> %c, %v5
  %ab = fadd <64 x float> %d, %e
  %all = fadd <64 x float> %ab, %f
  store volatile <64 x float> %all, ptr %out, align 32
  ret void
}

; Also verify spilling a loop-carried vector PHI right after PHIs (MBB head)
; emits a clean DiagnosticInfoUnsupported without crashing InlineSpiller.
define void @test_rvv_spill_loop_phi(i64 %n, ptr %p0, ptr %p1, ptr %p2, ptr %p3, ptr %p4, ptr %out) #0 {
entry:
  %i0 = load volatile <64 x float>, ptr %p0, align 32
  %i1 = load volatile <64 x float>, ptr %p1, align 32
  %i2 = load volatile <64 x float>, ptr %p2, align 32
  %i3 = load volatile <64 x float>, ptr %p3, align 32
  %i4 = load volatile <64 x float>, ptr %p4, align 32
  br label %loop

loop:
  %iv = phi i64 [ 0, %entry ], [ %iv.next, %loop ]
  %a0 = phi <64 x float> [ %i0, %entry ], [ %n0, %loop ]
  %a1 = phi <64 x float> [ %i1, %entry ], [ %n1, %loop ]
  %a2 = phi <64 x float> [ %i2, %entry ], [ %n2, %loop ]
  %a3 = phi <64 x float> [ %i3, %entry ], [ %n3, %loop ]
  %a4 = phi <64 x float> [ %i4, %entry ], [ %n4, %loop ]
  %n0 = fadd <64 x float> %a0, %a1
  %n1 = fadd <64 x float> %a1, %a2
  %n2 = fadd <64 x float> %a2, %a3
  %n3 = fadd <64 x float> %a3, %a4
  %n4 = fadd <64 x float> %a4, %a0
  %iv.next = add nuw nsw i64 %iv, 1
  %cond = icmp slt i64 %iv.next, %n
  br i1 %cond, label %loop, label %exit

exit:
  %s0 = fadd <64 x float> %n0, %n1
  %s1 = fadd <64 x float> %n2, %n3
  %s2 = fadd <64 x float> %s0, %s1
  %s3 = fadd <64 x float> %s2, %n4
  store volatile <64 x float> %s3, ptr %out, align 32
  ret void
}

attributes #0 = { nounwind vscale_range(4,4) }
