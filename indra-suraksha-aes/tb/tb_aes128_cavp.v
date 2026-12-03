`timescale 1ns/1ps
// =============================================================================
// tb_aes128_cavp.v — NIST CAVP AES-128 ECB Known-Answer Testbench
// Sources: FIPS 197 App B, NIST CAVS 11.1 GFSbox / VarKey / VarTxt
// All ciphertext values generated and verified with PyCryptodome (AES ECB).
// Run: iverilog -g2012 -o cavp tb_aes128_cavp.v <all RTL files> && vvp cavp
// =============================================================================
module tb_aes128_cavp;

    // ── DUT signals ────────────────────────────────────────────────────────
    reg          clk, rst, start;
    reg  [127:0] plaintext, key;
    wire         done, busy, uart_tx_line;

    aes128_engine uut (
        .clk          (clk),
        .rst          (rst),
        .start        (start),
        .plaintext    (plaintext),
        .key          (key),
        .done         (done),
        .busy         (busy),
        .uart_tx_line (uart_tx_line)
    );

    // ── Clock: 100 MHz (10 ns period) ──────────────────────────────────────
    initial clk = 0;
    always  #5 clk = ~clk;

    // ── Test-vector arrays (20 vectors) ───────────────────────────────────
    reg [127:0] tv_key [0:19];
    reg [127:0] tv_pt  [0:19];
    reg [127:0] tv_ct  [0:19];

    // ── Bookkeeping ────────────────────────────────────────────────────────
    integer i, pass_count, fail_count;
    reg     timed_out;

    // ── Timeout watchdog ───────────────────────────────────────────────────
    // Named blocks used for fork/disable pattern compatible with Icarus -g2012
    reg done_seen;

    task run_vector;
        input integer idx;
        begin
            plaintext = tv_pt[idx];
            key       = tv_key[idx];
            @(negedge clk); start = 1'b1;
            @(negedge clk); start = 1'b0;

            // Wait for done or timeout (10 000 cycles @ 10 ns = 100 µs)
            done_seen  = 1'b0;
            timed_out  = 1'b0;
            fork
                begin : WAIT_DONE
                    @(posedge done);
                    done_seen = 1'b1;
                    disable TIMEOUT;
                end
                begin : TIMEOUT
                    repeat (10000) @(posedge clk);
                    timed_out = 1'b1;
                    disable WAIT_DONE;
                end
            join

            #1; // 1 ns settle after done posedge

            if (timed_out) begin
                $display("TIMEOUT [%0d]: key=%h  pt=%h", idx, tv_key[idx], tv_pt[idx]);
                fail_count = fail_count + 1;
            end else if (uut.u_dp.state === tv_ct[idx]) begin
                $display("PASS    [%02d]: ct=%h", idx, uut.u_dp.state);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL    [%02d]: got=%h", idx, uut.u_dp.state);
                $display("              exp=%h", tv_ct[idx]);
                fail_count = fail_count + 1;
            end

            // Gap between vectors — let FSM return to IDLE
            repeat (20) @(posedge clk);
        end
    endtask

    initial begin
        $dumpfile("cavp.vcd");
        $dumpvars(0, tb_aes128_cavp);

        // ── Load test vectors ────────────────────────────────────────────
        // [ 0] FIPS 197 Appendix B
        tv_key[0]  = 128'h2b7e151628aed2a6abf7158809cf4f3c;
        tv_pt [0]  = 128'h3243f6a8885a308d313198a2e0370734;
        tv_ct [0]  = 128'h3925841d02dc09fbdc118597196a0b32;

        // [ 1] NIST CAVS 11.1 GFSbox — key=0, pt=0
        tv_key[1]  = 128'h00000000000000000000000000000000;
        tv_pt [1]  = 128'h00000000000000000000000000000000;
        tv_ct [1]  = 128'h66e94bd4ef8a2c3b884cfa59ca342b2e;

        // [ 2] NIST CAVS GFSbox
        tv_key[2]  = 128'h00000000000000000000000000000000;
        tv_pt [2]  = 128'hf34481ec3cc627bacd5dc3fb08f273e6;
        tv_ct [2]  = 128'h0336763e966d92595a567cc9ce537f5e;

        // [ 3] NIST CAVS GFSbox
        tv_key[3]  = 128'h00000000000000000000000000000000;
        tv_pt [3]  = 128'h9798c4640bad75c7c3227db910174e72;
        tv_ct [3]  = 128'ha9a1631bf4996954ebc093957b234589;

        // [ 4] NIST CAVS GFSbox
        tv_key[4]  = 128'h00000000000000000000000000000000;
        tv_pt [4]  = 128'h96ab5c2ff612d9dfaae8c31f30c42168;
        tv_ct [4]  = 128'hff4f8391a6a40ca5b25d23bedd44a597;

        // [ 5] NIST CAVS GFSbox
        tv_key[5]  = 128'h00000000000000000000000000000000;
        tv_pt [5]  = 128'h6a118a874519e64e9963798a503f1d35;
        tv_ct [5]  = 128'hdc43be40be0e53712f7e2bf5ca707209;

        // [ 6] NIST CAVS GFSbox
        tv_key[6]  = 128'h00000000000000000000000000000000;
        tv_pt [6]  = 128'hcb9fceec81286ca3e989bd979b0cb284;
        tv_ct [6]  = 128'h92beedab1895a94faa69b632e5cc47ce;

        // [ 7] NIST CAVS GFSbox
        tv_key[7]  = 128'h00000000000000000000000000000000;
        tv_pt [7]  = 128'hb26aeb1874e47ca8358ff22378f09144;
        tv_ct [7]  = 128'h459264f4798f6a78bacb89c15ed3d601;

        // [ 8] NIST CAVS GFSbox
        tv_key[8]  = 128'h00000000000000000000000000000000;
        tv_pt [8]  = 128'h58c8e00b2631686d54eab84b91f0aca1;
        tv_ct [8]  = 128'h08a4e2efec8a8e3312ca7460b9040bbf;

        // [ 9] NIST CAVS VarKey — key=FF..FF, pt=0
        tv_key[9]  = 128'hffffffffffffffffffffffffffffffff;
        tv_pt [9]  = 128'h00000000000000000000000000000000;
        tv_ct [9]  = 128'ha1f6258c877d5fcd8964484538bfc92c;

        // [10] NIST CAVS VarTxt — key=0, pt=FF..FF
        tv_key[10] = 128'h00000000000000000000000000000000;
        tv_pt [10] = 128'hffffffffffffffffffffffffffffffff;
        tv_ct [10] = 128'h3f5b8cc9ea855a0afa7347d23e8d664e;

        // [11] NIST CAVS VarKey — MSB set
        tv_key[11] = 128'h80000000000000000000000000000000;
        tv_pt [11] = 128'h00000000000000000000000000000000;
        tv_ct [11] = 128'h0edd33d3c621e546455bd8ba1418bec8;

        // [12] NIST CAVS VarKey
        tv_key[12] = 128'h40000000000000000000000000000000;
        tv_pt [12] = 128'h00000000000000000000000000000000;
        tv_ct [12] = 128'hc0cc0c5da5bd63acd44a80774fad5222;

        // [13] NIST CAVS VarKey
        tv_key[13] = 128'h20000000000000000000000000000000;
        tv_pt [13] = 128'h00000000000000000000000000000000;
        tv_ct [13] = 128'h2f0b4b71bc77851b9ca56d42eb8ff080;

        // [14] NIST CAVS VarKey
        tv_key[14] = 128'h10000000000000000000000000000000;
        tv_pt [14] = 128'h00000000000000000000000000000000;
        tv_ct [14] = 128'h6b1e2fffe8a114009d8fe22f6db5f876;

        // [15] NIST CAVS VarKey
        tv_key[15] = 128'h08000000000000000000000000000000;
        tv_pt [15] = 128'h00000000000000000000000000000000;
        tv_ct [15] = 128'h9aa042c315f94cbb97b62202f83358f5;

        // [16] Arbitrary (verified with PyCryptodome)
        tv_key[16] = 128'hdeadbeefdeadbeefdeadbeefdeadbeef;
        tv_pt [16] = 128'hdeadbeefdeadbeefdeadbeefdeadbeef;
        tv_ct [16] = 128'hd7e5e08c588ee967df9c326ecec3ee7e;

        // [17] NIST FIPS 197 App A.1 — reversed-byte key order
        tv_key[17] = 128'h0f0e0d0c0b0a09080706050403020100;
        tv_pt [17] = 128'h00112233445566778899aabbccddeeff;
        tv_ct [17] = 128'hf59d7cbf08fc47375511e6d9eecb6804;

        // [18] NIST FIPS 197 App A.1 — standard key order
        tv_key[18] = 128'h000102030405060708090a0b0c0d0e0f;
        tv_pt [18] = 128'h00112233445566778899aabbccddeeff;
        tv_ct [18] = 128'h69c4e0d86a7b0430d8cdb78070b4c55a;

        // [19] Arbitrary (verified with PyCryptodome)
        tv_key[19] = 128'h13111d7fe3944a17f307a78b4d2b30c5;
        tv_pt [19] = 128'h00000000000000000000000000000000;
        tv_ct [19] = 128'h8b65d04829d8a54b05bf2c18cb4409db;

        // ── Reset ─────────────────────────────────────────────────────────
        rst = 1; start = 0; plaintext = 0; key = 0;
        #20;
        @(posedge clk); rst = 0;
        @(posedge clk);

        pass_count = 0;
        fail_count = 0;

        // ── Run all vectors ───────────────────────────────────────────────
        for (i = 0; i < 20; i = i + 1)
            run_vector(i);

        // ── Summary ───────────────────────────────────────────────────────
        $display("");
        $display("=============================================");
        $display("CAVP RESULT: %0d / 20 PASSED", pass_count);
        if (fail_count == 0)
            $display("*** ALL PASS — NIST CAVP AES-128 VERIFIED ***");
        else
            $display("*** %0d VECTOR(S) FAILED ***", fail_count);
        $display("=============================================");
        $finish;
    end

endmodule
