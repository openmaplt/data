from time import time


class ObjectLoadingError(object):
    def __init__(this, msg, stackTrace):
        this.msg = msg
        this.stackTrace = stackTrace
        this.errorTime = time()
