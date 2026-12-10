`timescale 1ns / 1ps

module tb_sync_fifo;

    parameter DATA_WIDTH = 4;
    parameter DEPTH      = 16;

    reg                  clk;
    reg                  rst;
    reg                  wr_en;
    reg                  rd_en;
    reg [DATA_WIDTH-1:0] din;

    wire [DATA_WIDTH-1:0] dout;
    wire                  full;
    wire                  empty;

    integer errors = 0;
    integer step_errors = 0;

    sync_fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH)
    ) dut (
        .clk(clk),
        .rst(rst),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .din(din),
        .dout(dout),
        .full(full),
        .empty(empty)
    );

    always #5 clk = ~clk;

    task reset_fifo;
        begin
            rst   = 1;
            wr_en = 0;
            rd_en = 0;
            din   = 0;
            #10;
            rst   = 0;
            #10;
        end
    endtask

    task check_status(input expected_empty, input expected_full, input [8*32-1:0] test_name);
        begin
            if (empty !== expected_empty) begin
                $display("[ERROR] %s: Expected empty=%b, got %b", test_name, expected_empty, empty);
                errors = errors + 1;
                step_errors = step_errors + 1;
            end
            if (full !== expected_full) begin
                $display("[ERROR] %s: Expected full=%b, got %b", test_name, expected_full, full);
                errors = errors + 1;
                step_errors = step_errors + 1;
            end
        end
    endtask

    task write_data(input [DATA_WIDTH-1:0] data);
        begin
            @(negedge clk);
            wr_en = 1;
            rd_en = 0;
            din   = data;
            @(negedge clk);
            wr_en = 0;
        end
    endtask

    task read_and_check(input [DATA_WIDTH-1:0] expected_val, input [8*32-1:0] test_name);
        begin
            @(negedge clk);
            rd_en = 1;
            wr_en = 0;
            @(negedge clk);
            rd_en = 0;
            #1;
            if (dout !== expected_val) begin
                $display("[ERROR] %s: Read data mismatch! Expected %h, got %h", test_name, expected_val, dout);
                errors = errors + 1;
                step_errors = step_errors + 1;
            end
        end
    endtask

    reg [DATA_WIDTH-1:0] ref_fifo [0:DEPTH-1];
    integer ref_wr_ptr = 0;
    integer ref_rd_ptr = 0;
    integer ref_count  = 0;

    task ref_reset;
        begin
            ref_wr_ptr = 0;
            ref_rd_ptr = 0;
            ref_count  = 0;
        end
    endtask

    initial begin
        $dumpfile("sim/fifo.vcd");
        $dumpvars(0, tb_sync_fifo);

        clk = 0;
        rst = 0;
        wr_en = 0;
        rd_en = 0;
        din = 0;

        $display("Running synchronous FIFO tests...\n");

        // ----------------------------------------------------
        // Test 1: Reset Behavior
        // ----------------------------------------------------
        step_errors = 0;
        reset_fifo();
        check_status(1'b1, 1'b0, "Reset Test");
        if (step_errors == 0)
            $display("Basic Reset Test     : PASS");
        else
            $display("Basic Reset Test     : FAIL");

        // ----------------------------------------------------
        // Test 2: Basic Write and Read
        // ----------------------------------------------------
        step_errors = 0;
        write_data(4'hA);
        write_data(4'hB);
        write_data(4'hC);
        write_data(4'hD);

        read_and_check(4'hA, "Basic Read 1");
        read_and_check(4'hB, "Basic Read 2");
        read_and_check(4'hC, "Basic Read 3");
        read_and_check(4'hD, "Basic Read 4");
        check_status(1'b1, 1'b0, "Basic Read Empty Check");

        if (step_errors == 0)
            $display("Basic Write/Read test: PASS");
        else
            $display("Basic Write/Read test: FAIL");

        // ----------------------------------------------------
        // Test 3: Fill FIFO to Capacity
        // ----------------------------------------------------
        step_errors = 0;
        reset_fifo();
        for (integer i = 0; i < DEPTH; i = i + 1) begin
            write_data(i[DATA_WIDTH-1:0]);
        end
        check_status(1'b0, 1'b1, "Fill FIFO Full Check");

        if (step_errors == 0)
            $display("Full condition test  : PASS");
        else
            $display("Full condition test  : FAIL");

        // ----------------------------------------------------
        // Test 4: Overflow Protection
        // ----------------------------------------------------
        step_errors = 0;
        // Attempt extra writes while full
        write_data(4'hE);
        write_data(4'hF);
        check_status(1'b0, 1'b1, "Overflow Full Check");

        // Read back all original DEPTH items
        for (integer i = 0; i < DEPTH; i = i + 1) begin
            read_and_check(i[DATA_WIDTH-1:0], "Overflow Readback");
        end
        check_status(1'b1, 1'b0, "Overflow Empty Check");

        if (step_errors == 0)
            $display("Overflow test        : PASS");
        else
            $display("Overflow test        : FAIL");

        // ----------------------------------------------------
        // Test 5: Empty Condition
        // ----------------------------------------------------
        step_errors = 0;
        check_status(1'b1, 1'b0, "Empty Check");

        if (step_errors == 0)
            $display("Empty condition test : PASS");
        else
            $display("Empty condition test : FAIL");

        // ----------------------------------------------------
        // Test 6: Underflow Protection
        // ----------------------------------------------------
        step_errors = 0;
        // Attempt reads while empty
        @(negedge clk);
        rd_en = 1;
        @(negedge clk);
        rd_en = 0;
        #1;
        check_status(1'b1, 1'b0, "Underflow Check");

        // Verify FIFO still functions correctly after underflow
        write_data(4'h7);
        read_and_check(4'h7, "Post-Underflow R/W");
        check_status(1'b1, 1'b0, "Post-Underflow Empty Check");

        if (step_errors == 0)
            $display("Underflow test       : PASS");
        else
            $display("Underflow test       : FAIL");

        // ----------------------------------------------------
        // Test 7: Simultaneous Read and Write
        // ----------------------------------------------------
        step_errors = 0;
        reset_fifo();
        write_data(4'h1);
        write_data(4'h2);

        // Simultaneous R/W: Write 4'h3, Read 4'h1
        @(negedge clk);
        wr_en = 1;
        rd_en = 1;
        din   = 4'h3;
        @(negedge clk);
        wr_en = 0;
        rd_en = 0;
        #1;
        if (dout !== 4'h1) begin
            $display("[ERROR] Simultaneous R/W: Expected dout=1, got %h", dout);
            errors = errors + 1;
            step_errors = step_errors + 1;
        end

        read_and_check(4'h2, "Simultaneous R/W check 4'h2");
        read_and_check(4'h3, "Simultaneous R/W check 4'h3");

        if (step_errors == 0)
            $display("Simultaneous R/W test: PASS");
        else
            $display("Simultaneous R/W test: FAIL");

        // ----------------------------------------------------
        // Test 8: Pointer Wraparound
        // ----------------------------------------------------
        step_errors = 0;
        reset_fifo();
        for (integer k = 0; k < 30; k = k + 1) begin
            write_data(k[DATA_WIDTH-1:0]);
            read_and_check(k[DATA_WIDTH-1:0], "Wraparound Test");
        end
        check_status(1'b1, 1'b0, "Wraparound Empty Check");

        if (step_errors == 0)
            $display("Wraparound test      : PASS");
        else
            $display("Wraparound test      : FAIL");

        // ----------------------------------------------------
        // Test 9: Randomized Stress Test with Scoreboard
        // ----------------------------------------------------
        step_errors = 0;
        reset_fifo();
        ref_reset();

        for (integer r = 0; r < 200; r = r + 1) begin
            reg rand_wr, rand_rd;
            reg [DATA_WIDTH-1:0] rand_data;
            reg exp_full, exp_empty;
            reg ref_wr_valid, ref_rd_valid;

            rand_wr   = $random % 2;
            rand_rd   = $random % 2;
            rand_data = $random;

            @(negedge clk);
            wr_en = rand_wr;
            rd_en = rand_rd;
            din   = rand_data;

            ref_wr_valid = rand_wr && (ref_count < DEPTH);
            ref_rd_valid = rand_rd && (ref_count > 0);

            // Scoreboard update
            if (ref_wr_valid) begin
                ref_fifo[ref_wr_ptr] = rand_data;
                ref_wr_ptr = (ref_wr_ptr + 1) % DEPTH;
            end

            if (ref_rd_valid) begin
                ref_rd_ptr = (ref_rd_ptr + 1) % DEPTH;
            end

            case ({ref_wr_valid, ref_rd_valid})
                2'b10: ref_count = ref_count + 1;
                2'b01: ref_count = ref_count - 1;
                default: ref_count = ref_count;
            endcase

            // Match DUT flags against ref_count
            exp_full  = (ref_count == DEPTH);
            exp_empty = (ref_count == 0);

            @(posedge clk);
            #1;
            if (full !== exp_full) begin
                $display("[ERROR] Random Test Cycle %0d: Flag full mismatch! Expected %b, got %b", r, exp_full, full);
                errors = errors + 1;
                step_errors = step_errors + 1;
            end
            if (empty !== exp_empty) begin
                $display("[ERROR] Random Test Cycle %0d: Flag empty mismatch! Expected %b, got %b", r, exp_empty, empty);
                errors = errors + 1;
                step_errors = step_errors + 1;
            end
        end

        // Drain reference model
        while (ref_count > 0) begin
            read_and_check(ref_fifo[ref_rd_ptr], "Random Drain");
            ref_rd_ptr = (ref_rd_ptr + 1) % DEPTH;
            ref_count  = ref_count - 1;
        end

        if (step_errors == 0)
            $display("Randomized test      : PASS");
        else
            $display("Randomized test      : FAIL");

        // ----------------------------------------------------
        // Final Summary
        // ----------------------------------------------------
        $display("");
        if (errors == 0) begin
            $display("TEST PASSED");
        end else begin
            $display("TEST FAILED (%0d errors)", errors);
        end

        $finish;
    end

endmodule