module reset_sync(
    input  logic clk,
    input  logic arst_l,
    output logic rst_l
);

logic [1:0] reset;

always_ff @(posedge clk or negedge arst_l)
    begin
        if(!arst_l)
            begin
                reset <= 2'b00;
            end
        else 
            begin
                reset <= {reset[0] , 1'b1};
            end
    end

assign rst_l = reset[1];
    
endmodule
