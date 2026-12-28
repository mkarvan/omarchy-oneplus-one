import ctypes,struct,os,time
L=ctypes.CDLL(None,use_errno=True)
a=bytearray(112); struct.pack_into('=IIQ',a,0,0,112,0)  # hardware, cycles
b=(ctypes.c_char*112).from_buffer(a)
for cpu in range(4):
    os.sched_setaffinity(0,{cpu})
    fd=L.syscall(364,b,0,-1,-1,0)
    if fd<0: print('perf err',ctypes.get_errno()); break
    t=time.time(); s=struct.unpack('=Q',os.read(fd,8))[0]
    while time.time()-t<1: pass
    d=time.time()-t; e=struct.unpack('=Q',os.read(fd,8))[0]
    print('cpu',cpu,'MHz',round((e-s)/d/1e6))
