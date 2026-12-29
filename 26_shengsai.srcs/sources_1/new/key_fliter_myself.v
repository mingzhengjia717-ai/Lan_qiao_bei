module key_fliter_myself#(
    parameter cnt_MAX = 20'd999_999
)
(
    input clk,
    input rst,
    input key,
    
    output reg key_flag   
    );
    reg [19:0]cnt;
    
    always@(posedge clk or posedge rst)begin
        if(rst)begin
            cnt <= 20'd0;
        end
        else if(key == 1'd1)
            cnt <= 20'd0;
        else if(cnt == cnt_MAX)
            cnt <=   cnt_MAX;
        else   cnt <= cnt + 1'd1;
    end
    
    
        always@(posedge clk or posedge rst)begin
            if(rst)begin
                key_flag <= 1'd0;
            end
            else if(cnt == cnt_MAX - 1)
            //else if(cnt == cnt_MAX)
                key_flag <= 1'd1;
            else
                key_flag <= 1'd0;
        end
    
    
    
    
    
    
    
    
    
    
    
endmodule
