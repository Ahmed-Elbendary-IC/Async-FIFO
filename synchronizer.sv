module synchronizer #(
    parameter width_ptr = 5
)(
    input  logic                     clk, rst_l,
    input  logic [width_ptr - 1 : 0] async_data,
    output logic [width_ptr - 1 : 0] sync_data
);

logic [width_ptr - 1 : 0] ff1 , ff2;

always_ff@(posedge clk or negedge rst_l)
    begin
        if(!rst_l)
            begin
                ff1 <= 0;
                ff2 <= 0;
            end 
        else 
            begin
                ff1 <= async_data;
                ff2 <= ff1; 
            end
    end

assign sync_data = ff2;

endmodule
