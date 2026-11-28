module memory_fifo
    #(parameter
        width_data = 8,
        width_addr = 4
)(
    input  logic                     w_clk,
    input  logic                     w_en,
    // input  logic                     rd_en,
    input  logic [width_addr -1 : 0] w_addr,
    input  logic [width_addr -1 : 0] r_addr,
    input  logic [width_data -1 : 0] w_data,
    output logic [width_data -1 : 0] r_data
);

localparam depth = 1 << width_addr;
// localparam width_ptr = width_addr + 1;

logic [width_data - 1 :0] mem [0 : depth -1 ];

//---------------write------------------//
always_ff @(posedge w_clk)
    begin
        if(w_en)
            mem[w_addr] <= w_data; 
    end
//---------------read------------------//
    assign r_data = mem[r_addr]; 

//---------------read------------------//

// initial begin
//  $display("depth: %0d", depth);
// end

endmodule
