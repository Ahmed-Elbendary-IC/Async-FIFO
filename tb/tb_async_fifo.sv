`timescale 1ns/1ps

module tb_async_fifo();
    localparam width_data = 8;
    localparam width_addr = 4;
    localparam depth      = 1 << width_addr;

    logic rclk , wclk;
    logic arst_l;
    logic wr_en , rd_en;
    logic [width_data - 1 : 0] w_data;
    logic [width_data - 1 : 0] r_data;
    logic wfull , rempty;

logic [width_data - 1 : 0] expected [0: depth - 1];
integer i;
integer read_i;
integer write_i;
integer round_i;

top_async_fifo #(
    .width_data(width_data),
    .width_addr(width_addr)
) top_dut(
.wclk(wclk), 
.rclk(rclk),
.arst_l(arst_l),
.wr_en(wr_en), 
.rd_en(rd_en),
.w_data(w_data),
.r_data(r_data),
.rempty(rempty),
.wfull(wfull)
);

//----------------initial_clock-------------//
//------write-----//
initial
    begin
      wclk = 0;
      forever 
        begin
            #5 wclk = ~wclk;
        end
    end
//------read-----//
initial
    begin
      rclk = 0;
      forever 
        begin
            #7 rclk = ~rclk;
        end
    end

//----------------main_initial----------------//
initial 
    begin
//----------------initial_rst----------------//
        arst_l = 0;
        wr_en  = 0; rd_en  = 0;
        w_data = 0; 
        #50;
        arst_l = 1;
        repeat(3)@(posedge wclk);
        repeat(3)@(posedge rclk);

        if(wfull !== 0 || rempty !== 1)
            $fatal(1, "error: reset is incorrect");

        $display("reset done as initial");
//-----------------write_to_full_fifo-------------------//
        for(i = 0 ; i < depth ; i++)
            begin
                 expected[i] = 8'(i) + 8'h20;
                 write(expected[i]);
            end
//----------------check_is_fifo_full----------------//
        @(negedge wclk);
        if (wfull !== 1) 
            begin
                $fatal(1, "error1: how fifo is not full");
            end
            $display("full check passed");
//---------------tray writing and fifo is full-------//
        @(negedge wclk);
            w_data = 8'hff;
            wr_en  = 1;
        @(posedge wclk);
            #1;
        @(negedge wclk);
            wr_en  = 0;
        if (wfull !== 1) 
            begin
                $fatal(1, "error2: how fifo is not full");
            end
//----------------reading_all_fifo------------------//
        for(i = 0 ; i < depth ; i++)
            begin
                read(expected[i]);
            end
//--------------------check_empty------------------//
        wait(rempty === 1 );
        @(negedge rclk);

        if(rempty !== 1)
            $fatal(1, "error: how fifo is not empty");
        
        $display("empty check passed");
//----------tray_reading_during_fifo_is_empty---------//
        @(negedge rclk);
        rd_en = 1;
        @(posedge rclk);
        #1;
        @(negedge rclk);
        rd_en = 0;

        if(rempty !== 1)
            $fatal(1, "error: reading during empty is failed");

        $display("check reading during state empty");
//----------------------write_on_partial_fifo---------------//
        $display("starting write_on_partial_fifo");
        @(negedge wclk);
        for (i = 0; i < 5 ; i++ )
            begin
                expected[i] = 8'(i) + 8'ha2;
                write(expected[i]);
            end
        @(negedge wclk);
        if (wfull !== 0)
            $fatal(1, "error: full in partail_fifo is incorrect");

        $display("finish write_on_partial_fifo");
//--------------------read_from_partial_fifo-----------------//
        $display("start read_from_partial_fifo");
        // if (rempty !== 0)
        //     $fatal(1, "error: rempty in partail_fifo is incorrect");
        wait(rempty === 0);

        for(i = 0 ; i < 5 ; i ++)
            begin
                read(expected[i]);
            end

        wait (rempty === 1);
        $display("finish read_from_partial_fifo");
//---------------------read && write simultanously-----------------------------//
        $display("write and read together");
        wait(rempty === 1);
        
        @(negedge wclk);
        for (i = 0 ; i < 8 ; i++) 
            begin
                expected[i] = 8'(i) + 8'h40;
                write(expected[i]);
            end

        wait(rempty === 0);
        $display("fifo contains initial data");
        fork
            begin : read_process
                for (read_i = 0 ; read_i < 8 ; read_i ++ ) 
                   begin
                    // $display("READ: index=%0d expected=%h time=%0t",
                    //             read_i, expected[read_i], $time);
                      read(expected[read_i]);
                   end
            end

            begin : write_process
                for (write_i = 0 ; write_i < 8 ; write_i ++ ) 
                  begin
                    // $display("WRITE: index=%0d data=%h time=%0t",
                    //              write_i, 8'(write_i) + 8'h50, $time);
                      write(8'(write_i) + 8'h50);
                  end
            end
        join

        // wait(rempty === 1);
        $display("finish read and write together");

        $display("start read after write in fork");
        for (read_i = 0 ; read_i < 8 ; read_i ++)
            begin
                read(8'(read_i) + 8'h50);
            end
        wait(rempty === 1);
        $display("finish read after write in fork");
//--------------test_pointer_after_2_round(32-bit)-------------//
        $display("start test_pointer");
        for(round_i = 0 ; round_i < 2 ; round_i ++)
            begin
                wait(wfull === 0);

               for (i = 0; i < depth ; i++)
                    begin : write_16_element_and_return_again_write_16
                        if(round_i == 0)
                            begin
                                expected[i] = 8'(i) + 8'h60;
                                write(expected[i]);
                            end
                        else
                            begin
                               expected[i] = 8'(i) + 8'h70;
                                write(expected[i]) ;
                            end
                    end         
        //------check full------// 
                     @(negedge wclk);
                     if(wfull !== 1)
                         $fatal(1, "error: fifo not full in ptr");

                     $display("round %0d: full check passed", round_i);

                     for(i = 0 ; i < depth ; i++)
                         begin
                             read(expected[i]);
                         end
        //------check empty------// 

                    //  if(rempty !== 1)
                    //      $fatal("error: fifo not empty in ptr");
                     wait(rempty === 1);
                     $display("round %0d: empty check passed", round_i);
            end
        $display("finish test_pointer_passed_after_32_increments"); // depth = 16 , width_ptr = 5

//--------------------finish-----------------------//
        $display("-----------------------------");
        $display("----all test are finished----");
        $display("-----------------------------");

        #20;
        $finish;
    end 

task write(input logic [width_data - 1 : 0] data);
    begin
        @(negedge wclk);
            if(wfull !== 0)
                $fatal(1, "error: fifo is full befor write");

        wr_en = 1;
        w_data = data;
        @(posedge wclk);
        #1;
        @(negedge wclk);
        wr_en = 0;
    end
endtask

task read(input logic [width_data - 1 : 0] exp_data);
    begin
        // if(rempty !== 1)
        //     $fatal("error: the fifo is not rempty");
        wait(rempty === 0);

    @(negedge rclk) ;
        if (r_data !== exp_data)
            begin
                $display("error: data mismatch");
                $display("Expected = %h", exp_data);
                $display("Actual   = %h", r_data);
                $display("Time     = %0t", $time);
                $fatal  (1, "read test failed");
            end
    
    rd_en = 1;
    @(posedge rclk);
    #1;
    @(negedge rclk);
    rd_en = 0;

    end
endtask

initial 
    begin
        $dumpfile("async_fifo.vcd");
        $dumpvars(0, tb_async_fifo);
    end

endmodule

