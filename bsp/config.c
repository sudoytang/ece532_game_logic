#include "xparameters.h"
#include "xaxidma.h"
#include "xaxivdma.h"
#include "xintc.h"

XIntc_Config XIntc_ConfigTable[] = {{
    .DeviceId = XPAR_INTC_0_DEVICE_ID,
    .BaseAddress = XPAR_INTC_0_BASEADDR,
    .AckBeforeService = 1, /* Only the UART is edge triggered. */
    .FastIntr = 1,
    .IntVectorAddr = 0x10,
    .NumberofIntrs = XPAR_INTC_MAX_NUM_INTR_INPUTS,
    .VectorAddrWidth = 32,
    .Options = XIN_SVC_SGL_ISR_OPTION
}};

/* The final Vivado project adds a simple MM2S audio channel. */
XAxiDma_Config XAxiDma_ConfigTable[] = {{
    .DeviceId = XPAR_AXIDMA_0_DEVICE_ID,
    .BaseAddr = XPAR_AXIDMA_0_BASEADDR,
    .HasMm2S = 1,
    .Mm2SDataWidth = 32,
    .S2MmDataWidth = 32,
    .Mm2sNumChannels = 1,
    .S2MmNumChannels = 1,
    .Mm2SBurstSize = 16,
    .S2MmBurstSize = 16,
    .AddrWidth = 32,
    .SgLengthWidth = 14
}};

/* Same read-only channel configuration for both layers. */
#define VIDEO(id, base) { \
    .DeviceId = (id), .BaseAddress = (base), .MaxFrameStoreNum = 3, \
    .HasMm2S = 1, .Mm2SWordLen = 32, .S2MmWordLen = 64, \
    .EnableVIDParamRead = 1, .UseFsync = 1, .FlushonFsync = 1, \
    .Mm2SBufDepth = 512, .S2MmBufDepth = 512, .InternalGenLock = 1, \
    .S2MmSOF = 1, .Mm2SStreamWidth = 16, .S2MmStreamWidth = 32, \
    .Mm2SDlyCntrEn = 1, .Mm2SFrmCntrEn = 1, .S2MmDlyCntrEn = 1, \
    .S2MmFrmCntrEn = 1, .AddrWidth = 32 \
}

XAxiVdma_Config XAxiVdma_ConfigTable[] = {
    VIDEO(XPAR_VDMA_BG_DEVICE_ID, XPAR_VDMA_BG_BASEADDR),
    VIDEO(XPAR_VDMA_FG0_DEVICE_ID, XPAR_VDMA_FG0_BASEADDR)
};
