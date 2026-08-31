#!/bin/bash
set -x
hostname; date; pwd
cat /etc/redhat-release
export X509_USER_PROXY="$PWD/x509up"

cat > inner.sh << 'INNER'
#!/bin/bash
set -x
START=$PWD
source /cvmfs/cms.cern.ch/cmsset_default.sh
export JOB_SEED=$RANDOM
export SCRAM_ARCH=el9_amd64_gcc12
CMSSW_VERSION=CMSSW_15_0_10_patch2
scram project CMSSW $CMSSW_VERSION || exit 1
cd $CMSSW_VERSION/src
eval `scram runtime -sh`
cd $START
which cmsRun || { echo "cmsRun NOT ON PATH"; exit 127; }
cmsRun dY_gridpack_gen.py
INNER
chmod +x inner.sh

/cvmfs/cms.cern.ch/common/cmssw-el9 -- ./inner.sh
RC=$?
echo "cmsRun exit code: $RC"
ls -la *.root
[ $RC -ne 0 ] && exit $RC

DEST="root://bruxmg.hep.brown.edu:1094//store/user/cmauceri/diracx-test/dY_gridpack_$(date +%s)_${RANDOM}.root"
if xrdcp -f dy_out.root "$DEST"; then
    echo "STAGEOUT OK $DEST"
else
    echo "STAGEOUT FAILED rc=$?"
    exit 1
fi
