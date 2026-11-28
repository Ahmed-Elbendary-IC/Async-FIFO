module top_async_fifo #(
    parameter width_data = 8,
    parameter width_addr = 4
 )( 
    input  logic wclk , rclk,
    input  logic arst_l,
    input  logic wr_en , rd_en,
    input  logic [width_data - 1 : 0] w_data,
    output logic [width_data - 1 : 0] r_data,
    output logic rempty , wfull
);
    
    localparam width_ptr = width_addr + 1;
	logic wrst_l , rrst_l;
//---------------------accepted_signal_ptr(winc , rinc)----------------//
logic winc , rinc;
assign winc = (wr_en && !wfull);
assign rinc = (rd_en && !rempty);
//--------------------comb_current_next_ptr(read && write)------------------------//
logic [width_ptr - 1 : 0] wbin , rbin;
logic [width_ptr - 1 : 0] wbin_next , rbin_next;
assign wbin_next = wbin + {{(width_ptr - 1){1'b0}},winc};
assign rbin_next = rbin + {{(width_ptr - 1){1'b0}},rinc};
//------------------sequintial_write_ptr---------------------//
always_ff @(posedge wclk or negedge wrst_l)
    begin 
        if (!wrst_l) begin
              wbin <= 0;
           end
        else 
             wbin <= wbin_next;
     end
//------------------sequintial_read_ptr---------------------//
always_ff @(posedge rclk or negedge rrst_l)
    begin 
        if (!rrst_l) begin
              rbin <= 0;
           end
        else 
             rbin <= rbin_next;
     end
//--------------------signal_gray---------------------------//
logic [width_ptr - 1 : 0] wgray , rgray;
logic [width_ptr - 1 : 0] wgray_next, rgray_next;
//------------------write_bin_to_gray_local-----------------//
bin2gray #(.width(width_ptr)) wbin2gray(
.bin(wbin),
.gray(wgray)
);
//------------------read_bin_to_gray_current-----------------//
bin2gray #(.width(width_ptr)) rbin2gray(
.bin(rbin),
.gray(rgray)
);
//------------------write_bin_to_gray_next-----------------//
bin2gray #(.width(width_ptr)) wbin2gray_next(
.bin(wbin_next),
.gray(wgray_next)
);
//------------------read_bin_to_gray_next-----------------//
bin2gray #(.width(width_ptr)) rbin2gray_next(
.bin(rbin_next),
.gray(rgray_next)
);
// -------------------------------------------------------------------//
// -----------------------reset_synchronizer--------------------------//
// logic wrst_l , rrst_l; // this is logic is going to up in this code because used it in ptr
    //----write----//
reset_sync rst_w(
.clk(wclk),
.arst_l(arst_l),
.rst_l(wrst_l)
);
    //----read----//
reset_sync rst_r(
.clk(rclk),
.arst_l(arst_l),
.rst_l(rrst_l)
);
// -------------------------------------------------------------------//
// -----------------------synchronizer--------------------------------//
logic [width_ptr - 1 : 0] wgray_rsync;
logic [width_ptr - 1 : 0] rgray_wsync;
//----------------------read_to_write----------------//
synchronizer #(.width_ptr(width_ptr)) sunc_r2w(
.clk(wclk),
.rst_l(wrst_l),
.async_data(rgray),
.sync_data(rgray_wsync)          
);
//---------------------write_to_read-----------------//
synchronizer #(.width_ptr(width_ptr)) sunc_w2r(
.clk(rclk),
.rst_l(rrst_l),
.async_data(wgray),
.sync_data(wgray_rsync)            
);
// ------------------------------------------------------------------//
// -----------------------full&&empty--------------------------------//
logic wfull_next , rempty_next;
//--------------------full_comb----------------------------//
check_full #(.width_ptr(width_ptr)) full_c(
.wgray_next (wgray_next),
.rgray_wsync(rgray_wsync),
.wfull      (wfull_next)    
);
//---------------------empty_comb--------------------------//
check_empty #(.width_ptr(width_ptr)) empty_c(
.rgray_next (rgray_next),
.wgray_rsync(wgray_rsync),
.rempty     (rempty_next)    
);
//---------------------full_sequential--------------------------//
always_ff @(posedge wclk or negedge wrst_l) 
    begin
        if(!wrst_l)
            wfull <= 0;
        else 
            wfull <= wfull_next;
    end
//---------------------empty_sequential--------------------------//
always_ff @(posedge rclk or negedge rrst_l) 
    begin
        if(!rrst_l)
            rempty <= 1;
        else 
            rempty <= rempty_next;
    end

// ------------------------------------------------------------------//
// ----------------------------memory--------------------------------//
//---------------address by current binary signal--------------------// 
logic [width_addr - 1 : 0] waddr;
logic [width_addr - 1 : 0] raddr;
assign waddr = wbin[width_addr - 1 : 0];
assign raddr = rbin[width_addr - 1 : 0];

memory_fifo #(
    .width_data(width_data),
    .width_addr(width_addr)
) 
mem_c(
.w_clk(wclk),
.w_en(winc),  //using (winc) rather than (wr_en) because (wr_en) is just write order and but (winc) is accepted write order
.w_addr(waddr),
.r_addr(raddr),
.w_data(w_data),
.r_data(r_data)
);
endmodule